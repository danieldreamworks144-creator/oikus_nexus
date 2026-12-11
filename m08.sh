#!/usr/bin/env bash
# =============================================================
# OikusNexus — m08.sh  (Milestone 8, patched)
# Incidents: report, anonymous, workflow, map data, share-as-alert
# Fixes: audit-in-transaction for incident create + update
# Run from oikusnexus/ root:  chmod +x m08.sh && ./m08.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/alarms/alarms.service.ts" ]; then
  echo "Run from oikusnexus/ root; M7 first." >&2; exit 1
fi

echo "→ M8: incidents (audit-in-transaction)"

cat > packages/shared/src/incident.ts <<'EOF'
export type IncidentCategory =
  | "SUSPICIOUS_PERSON" | "SUSPICIOUS_VEHICLE" | "THEFT" | "VANDALISM"
  | "NOISE" | "FIRE_HAZARD" | "OTHER";
export type IncidentStatus = "NEW" | "UNDER_REVIEW" | "RESOLVED";
EOF
grep -q '"./incident"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./incident";' >> packages/shared/src/index.ts

mkdir -p apps/api/src/incidents/dto

cat > apps/api/src/incidents/dto/create-incident.dto.ts <<'EOF'
import { ArrayMaxSize, IsArray, IsBoolean, IsIn, IsObject, IsOptional, IsString, IsUUID, Length } from "class-validator";
const CATEGORIES = ["SUSPICIOUS_PERSON", "SUSPICIOUS_VEHICLE", "THEFT", "VANDALISM", "NOISE", "FIRE_HAZARD", "OTHER"];
export class CreateIncidentDto {
  @IsIn(CATEGORIES) category!: string;
  @IsString() @Length(3, 2000) description!: string;
  @IsOptional() @IsArray() @ArrayMaxSize(5)
  media?: Array<{ url: string; type: "image" | "video" }>;
  @IsOptional() @IsObject()
  location?: { lat?: number; lng?: number; label?: string };
  @IsOptional() @IsUUID() unitId?: string;
  @IsOptional() @IsBoolean() anonymous?: boolean;
}
EOF

cat > apps/api/src/incidents/dto/update-incident.dto.ts <<'EOF'
import { IsIn, IsOptional, IsString, Length } from "class-validator";
const STATUSES = ["NEW", "UNDER_REVIEW", "RESOLVED"];
export class UpdateIncidentDto {
  @IsOptional() @IsIn(STATUSES) status?: string;
  @IsOptional() @IsString() @Length(0, 2000) adminNotes?: string;
}
EOF

cat > apps/api/src/incidents/dto/share-as-alert.dto.ts <<'EOF'
import { IsIn, IsOptional, IsString, Length } from "class-validator";
export class ShareAsAlertDto {
  @IsOptional() @IsString() @Length(3, 120) title?: string;
  @IsOptional() @IsString() @Length(10, 2000) body?: string;
  @IsOptional() @IsIn(["NORMAL", "IMPORTANT", "EMERGENCY"]) priority?: string;
}
EOF

# ── Service: ALL writes + audit in one tx ──
cat > apps/api/src/incidents/incidents.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { CreateIncidentDto } from "./dto/create-incident.dto";
import { UpdateIncidentDto } from "./dto/update-incident.dto";
import { ShareAsAlertDto } from "./dto/share-as-alert.dto";

@Injectable()
export class IncidentsService {
  constructor(private gateway: VisitsGateway, private notify: NotificationsService) {}

  async create(estateId: string, userId: string, role: string, dto: CreateIncidentDto, ip: string) {
    const isStaff = ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"].includes(role);
    let unitId: string | null = dto.unitId ?? null;
    if (unitId) {
      const unit = await withTenant(estateId, (tx) =>
        tx.unit.findFirst({ where: { id: unitId!, estateId, deletedAt: null } })
      );
      if (!unit) throw new NotFoundException("Unit not found");
    }
    if (!isStaff && unitId) {
      const m = await withTenant(estateId, (tx) =>
        tx.householdMember.findUnique({ where: { userId_unitId: { userId, unitId: unitId! } } })
      );
      if (!m) throw new ForbiddenException("Not a member of this unit");
    }
    const anonymous = dto.anonymous === true && !isStaff;

    const incident = await withTenant(estateId, async (tx) => {
      const i = await tx.incident.create({
        data: {
          estateId, category: dto.category as any, description: dto.description,
          media: (dto.media ?? []) as any, location: (dto.location ?? null) as any,
          reporterId: anonymous ? null : userId, status: "NEW"
        }
      });
      await tx.auditLog.create({
        data: { estateId, actorId: anonymous ? null : userId, actorRole: role,
                action: "INCIDENT_CREATED", entityType: "Incident", entityId: i.id,
                after: { category: dto.category, anonymous }, ip }
      });
      return i;
    });

    const user = await withTenant(estateId, (tx) =>
      tx.user.findUnique({ where: { id: userId }, select: { name: true } })
    );
    const staffIds = await this.getStaffIds(estateId);
    const payload = {
      incidentId: incident.id, category: incident.category, status: incident.status,
      unitId, anonymous, createdAt: incident.createdAt.toISOString()
    };
    for (const sid of staffIds) this.gateway.emitToUser(sid, "incident:created", payload);
    this.notify.notifyMany(staffIds, {
      title: "New " + String(incident.category).replace(/_/g, " ").toLowerCase() + " incident",
      body: anonymous ? "Anonymous report"
                       : (user?.name ?? "Someone") + " reported: " + incident.description.slice(0, 80),
      data: { type: "incident", incidentId: incident.id }
    }).catch(() => {});

    return this.redactIfAnonymous(incident, userId, role);
  }

  async list(estateId: string, userId: string, role: string,
             filters: { status?: string; category?: string; from?: string; to?: string; page?: number; pageSize?: number }) {
    const page = Math.max(1, filters.page ?? 1);
    const pageSize = Math.min(200, Math.max(1, filters.pageSize ?? 50));
    const isStaff = ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"].includes(role);
    return withTenant(estateId, async (tx) => {
      const where: any = { estateId };
      if (filters.status) where.status = filters.status;
      if (filters.category) where.category = filters.category;
      if (filters.from) where.createdAt = { ...(where.createdAt || {}), gte: new Date(filters.from) };
      if (filters.to) where.createdAt = { ...(where.createdAt || {}), lte: new Date(filters.to) };
      if (!isStaff) where.reporterId = userId;
      const [rows, total] = await Promise.all([
        tx.incident.findMany({ where, orderBy: { createdAt: "desc" },
                               skip: (page - 1) * pageSize, take: pageSize }),
        tx.incident.count({ where })
      ]);
      const reporterIds = Array.from(new Set(rows.map((r) => r.reporterId).filter(Boolean))) as string[];
      const reporters = await tx.user.findMany({
        where: { id: { in: reporterIds }, estateId }, select: { id: true, name: true }
      });
      const map = new Map(reporters.map((r) => [r.id, r.name]));
      return {
        data: rows.map((r) => ({ ...r, anonymous: r.reporterId === null,
                                 reporterName: r.reporterId ? map.get(r.reporterId) ?? null : null })),
        page, pageSize, total, pages: Math.ceil(total / pageSize)
      };
    });
  }

  async get(estateId: string, userId: string, role: string, incidentId: string) {
    const incident = await withTenant(estateId, (tx) =>
      tx.incident.findFirst({ where: { id: incidentId, estateId } })
    );
    if (!incident) throw new NotFoundException("Incident not found");
    const isStaff = ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"].includes(role);
    if (!isStaff && incident.reporterId !== userId) throw new ForbiddenException();
    return this.redactIfAnonymous(incident, userId, role);
  }

  async update(estateId: string, userId: string, incidentId: string, dto: UpdateIncidentDto, ip: string) {
    const before = await withTenant(estateId, (tx) =>
      tx.incident.findFirst({ where: { id: incidentId, estateId } })
    );
    if (!before) throw new NotFoundException("Incident not found");
    if (before.status === "RESOLVED" && dto.status && dto.status !== "RESOLVED") {
      throw new BadRequestException("Cannot reopen a resolved incident");
    }

    // Update + audit in same transaction
    const after = await withTenant(estateId, async (tx) => {
      const a = await tx.incident.update({
        where: { id: incidentId },
        data: { status: dto.status ? (dto.status as any) : undefined, adminNotes: dto.adminNotes ?? undefined }
      });
      await tx.auditLog.create({
        data: { estateId, actorId: userId, actorRole: "ESTATE_ADMIN",
                action: "INCIDENT_UPDATED", entityType: "Incident", entityId: incidentId,
                before: { status: before.status, adminNotes: before.adminNotes },
                after: { status: a.status, adminNotes: a.adminNotes }, ip }
      });
      return a;
    });

    const staffIds = await this.getStaffIds(estateId);
    for (const sid of staffIds) this.gateway.emitToUser(sid, "incident:updated", { incidentId, status: after.status });
    return after;
  }

  async shareAsAlert(estateId: string, userId: string, incidentId: string, dto: ShareAsAlertDto, ip: string) {
    const incident = await withTenant(estateId, (tx) =>
      tx.incident.findFirst({ where: { id: incidentId, estateId } })
    );
    if (!incident) throw new NotFoundException("Incident not found");

    const title = dto.title ?? "Community alert — " + String(incident.category).replace(/_/g, " ").toLowerCase();
    const body = dto.body ?? incident.description;
    const priority = (dto.priority ?? "IMPORTANT") as "NORMAL" | "IMPORTANT" | "EMERGENCY";

    // Notice + audit in same transaction
    const notice = await withTenant(estateId, async (tx) => {
      const n = await tx.notice.create({
        data: { estateId, title, body, priority, audience: { scope: "all" } as any, sentBy: userId }
      });
      await tx.auditLog.create({
        data: { estateId, actorId: userId, actorRole: "ESTATE_ADMIN",
                action: "INCIDENT_SHARED_AS_ALERT", entityType: "Incident", entityId: incidentId,
                after: { noticeId: n.id, priority }, ip }
      });
      return n;
    });

    this.gateway.emitToEstate(estateId, "notice:new", {
      noticeId: notice.id, title: notice.title, body: notice.body,
      priority: notice.priority, sentAt: notice.sentAt.toISOString()
    });
    const residents = await withTenant(estateId, (tx) =>
      tx.user.findMany({
        where: { estateId, status: "ACTIVE", role: { in: ["RESIDENT", "HOUSEHOLD_MEMBER"] } },
        select: { id: true }
      })
    );
    this.notify.notifyMany(residents.map((r) => r.id), {
      title: "📢 " + title, body: body.slice(0, 120),
      data: { type: "community_alert", incidentId, noticeId: notice.id }
    }).catch(() => {});

    return { notice, incidentId };
  }

  private async getStaffIds(estateId: string): Promise<string[]> {
    const staff = await withTenant(estateId, (tx) =>
      tx.user.findMany({
        where: { estateId, status: "ACTIVE", role: { in: ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"] } },
        select: { id: true }
      })
    );
    return staff.map((s) => s.id);
  }

  private redactIfAnonymous(incident: any, userId: string, role: string) {
    const isStaff = ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"].includes(role);
    const anonymous = incident.reporterId === null;
    return {
      ...incident, anonymous,
      reporterId: isStaff ? incident.reporterId : (incident.reporterId === userId ? userId : null)
    };
  }
}
EOF

cat > apps/api/src/incidents/incidents.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Patch, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { IncidentsService } from "./incidents.service";
import { CreateIncidentDto } from "./dto/create-incident.dto";
import { UpdateIncidentDto } from "./dto/update-incident.dto";
import { ShareAsAlertDto } from "./dto/share-as-alert.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";

@Controller("incidents")
export class IncidentsController {
  constructor(private incidents: IncidentsService) {}
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Post()
  create(@CurrentUser() u: AuthUser, @Body() dto: CreateIncidentDto, @Req() req: Request) {
    return this.incidents.create(requireEstate(u), u.userId, u.role, dto, req.ip ?? "");
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get()
  list(@CurrentUser() u: AuthUser,
       @Query("status") status?: string, @Query("category") category?: string,
       @Query("from") from?: string, @Query("to") to?: string,
       @Query("page") page?: string, @Query("pageSize") pageSize?: string) {
    return this.incidents.list(requireEstate(u), u.userId, u.role, {
      status, category, from, to,
      page: page ? Number(page) : undefined,
      pageSize: pageSize ? Number(pageSize) : undefined
    });
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get(":id")
  get(@CurrentUser() u: AuthUser, @Param("id") id: string) {
    return this.incidents.get(requireEstate(u), u.userId, u.role, id);
  }
  @Roles("ESTATE_ADMIN") @Patch(":id")
  update(@CurrentUser() u: AuthUser, @Param("id") id: string, @Body() dto: UpdateIncidentDto, @Req() req: Request) {
    return this.incidents.update(requireEstate(u), u.userId, id, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Post(":id/share-as-alert")
  shareAsAlert(@CurrentUser() u: AuthUser, @Param("id") id: string, @Body() dto: ShareAsAlertDto, @Req() req: Request) {
    return this.incidents.shareAsAlert(requireEstate(u), u.userId, id, dto, req.ip ?? "");
  }
}
EOF

cat > apps/api/src/incidents/incidents.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { IncidentsController } from "./incidents.controller";
import { IncidentsService } from "./incidents.service";
import { VisitsModule } from "../visits/visits.module";
@Module({
  imports: [VisitsModule],
  controllers: [IncidentsController],
  providers: [IncidentsService]
})
export class IncidentsModule {}
EOF

node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("IncidentsModule")) {
  src = src.replace(
    'import { AlarmsModule } from "./alarms/alarms.module";',
    'import { AlarmsModule } from "./alarms/alarms.module";\nimport { IncidentsModule } from "./incidents/incidents.module";'
  );
  src = src.replace("UploadsModule, AlarmsModule]", "UploadsModule, AlarmsModule, IncidentsModule]");
  fs.writeFileSync(p, src);
}
JS

cat > apps/api/test/m08.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import type { AddressInfo } from "net";
import { io as ioClient, type Socket } from "socket.io-client";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";

let app: INestApplication, prisma: PrismaService, jwt: JwtService;
let port: number, baseUrl: string;
let estateId: string, unitId: string, unit2Id: string;
let adminId: string, guardId: string, residentId: string, resident2Id: string;
let adminToken: string, guardToken: string, residentToken: string, resident2Token: string;

const sign = (sub: string, eId: string, role: string) =>
  jwt.sign({ sub, estateId: eId, role, jti: `t-${sub}-${Date.now()}-${Math.random()}` },
           { secret: process.env.JWT_ACCESS_SECRET!, expiresIn: "15m" });

beforeAll(async () => {
  const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
  app = mod.createNestApplication();
  app.setGlobalPrefix("api/v1");
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.init();
  await app.listen(0);
  port = (app.getHttpServer().address() as AddressInfo).port;
  baseUrl = `http://localhost:${port}/api/v1`;
  prisma = app.get(PrismaService);
  jwt = app.get(JwtService, { strict: false });

  const now = Date.now();
  const c = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    const e = await tx.estate.create({ data: { name: "M8", slug: `m8-${now}` } });
    const uA1 = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const uA2 = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "2", displayName: "A2" } });
    const adm = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349666000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const g = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349666000002", name: "Guard", role: "GUARD", status: "ACTIVE" } });
    const r1 = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349666000003", name: "R1", role: "RESIDENT", status: "ACTIVE" } });
    const r2 = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349666000004", name: "R2", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r1.id, unitId: uA1.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r2.id, unitId: uA2.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { e: e.id, uA1: uA1.id, uA2: uA2.id, adm: adm.id, g: g.id, r1: r1.id, r2: r2.id };
  });
  estateId = c.e; unitId = c.uA1; unit2Id = c.uA2;
  adminId = c.adm; guardId = c.g; residentId = c.r1; resident2Id = c.r2;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  guardToken = sign(guardId, estateId, "GUARD");
  residentToken = sign(residentId, estateId, "RESIDENT");
  resident2Token = sign(resident2Id, estateId, "RESIDENT");
});

afterAll(async () => {
  await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    await tx.estate.deleteMany({ where: { id: estateId } });
  });
  await app.close();
});

function connectSocket(token: string): Promise<Socket> {
  return new Promise((resolve, reject) => {
    const s = ioClient(`http://localhost:${port}`, { auth: { token }, transports: ["websocket"], reconnection: false });
    s.once("connect", () => resolve(s));
    s.once("connect_error", reject);
  });
}
function waitEvent(s: Socket, ev: string, t = 2000) {
  return new Promise<any>((res, rej) => {
    const h = setTimeout(() => rej(new Error(`timeout: ${ev}`)), t);
    s.once(ev, (d) => { clearTimeout(h); res(d); });
  });
}

describe("M8 / Create incident", () => {
  it("with photo + location", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "SUSPICIOUS_PERSON", description: "Man loitering",
              media: [{ url: "https://x.y/p.jpg", type: "image" }],
              location: { lat: 6.4474, lng: 3.4702, label: "Near transformer" }, unitId }).expect(201);
    expect(r.body.anonymous).toBe(false);
    expect(r.body.media).toHaveLength(1);
    expect(r.body.location.lat).toBe(6.4474);
  });
  it("anonymous → reporterId null", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "NOISE", description: "Loud party", anonymous: true }).expect(201);
    expect(r.body.anonymous).toBe(true);
    expect(r.body.reporterId).toBeNull();
  });
});

describe("M8 / Staff WS broadcast", () => {
  it("guard + admin both receive incident:created", async () => {
    const gS = await connectSocket(guardToken);
    const aS = await connectSocket(adminToken);
    try {
      const gEv = waitEvent(gS, "incident:created", 2000);
      const aEv = waitEvent(aS, "incident:created", 2000);
      const r = await request(app.getHttpServer()).post("/api/v1/incidents")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ category: "THEFT", description: "Bike stolen" }).expect(201);
      expect((await gEv).incidentId).toBe(r.body.id);
      expect((await aEv).incidentId).toBe(r.body.id);
    } finally { gS.disconnect(); aS.disconnect(); }
  });
});

describe("M8 / Audit-in-transaction (fixes finding #2)", () => {
  it("incident count matches INCIDENT_CREATED audit count", async () => {
    const stats = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return {
        incidents: await tx.incident.count({ where: { estateId } }),
        audit: await tx.auditLog.count({ where: { estateId, action: "INCIDENT_CREATED" } })
      };
    });
    expect(stats.audit).toBe(stats.incidents);
  });

  it("INCIDENT_UPDATED count matches status changes", async () => {
    const before = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.count({ where: { estateId, action: "INCIDENT_UPDATED" } });
    });
    const c = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "OTHER", description: "Something" }).expect(201);
    await request(app.getHttpServer()).patch(`/api/v1/incidents/${c.body.id}`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ status: "UNDER_REVIEW" }).expect(200);
    const after = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.count({ where: { estateId, action: "INCIDENT_UPDATED" } });
    });
    expect(after - before).toBe(1);
  });
});

describe("M8 / Share as alert", () => {
  it("creates notice + WS broadcast + audit in same tx", async () => {
    const s = await connectSocket(residentToken);
    try {
      const r = await request(app.getHttpServer()).post("/api/v1/incidents")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ category: "SUSPICIOUS_VEHICLE", description: "Black SUV idling" }).expect(201);
      const ev = waitEvent(s, "notice:new", 2000);
      const share = await request(app.getHttpServer()).post(`/api/v1/incidents/${r.body.id}/share-as-alert`)
        .set("Authorization", `Bearer ${adminToken}`).send({ priority: "IMPORTANT" }).expect(201);
      expect((await ev).noticeId).toBe(share.body.notice.id);

      const noticeCount = await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.notice.count({ where: { id: share.body.notice.id } });
      });
      expect(noticeCount).toBe(1);

      const auditCount = await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.auditLog.count({
          where: { estateId, entityId: r.body.id, action: "INCIDENT_SHARED_AS_ALERT" }
        });
      });
      expect(auditCount).toBe(1);
    } finally { s.disconnect(); }
  });
});
EOF

echo ""
echo "✅ m08.sh applied."
