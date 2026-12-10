#!/usr/bin/env bash
# =============================================================
# OikusNexus — m08.sh  (Milestone 8)
# Incidents: report, anonymous, workflow, map data, share-as-alert
# Run from oikusnexus/ root:  chmod +x m08.sh && ./m08.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/alarms/alarms.service.ts" ]; then
  echo "Run from oikusnexus/ root; M7 first." >&2; exit 1
fi

echo "→ M8: incidents"

# ── Shared types ──
cat > packages/shared/src/incident.ts <<'EOF'
export type IncidentCategory =
  | "SUSPICIOUS_PERSON" | "SUSPICIOUS_VEHICLE" | "THEFT" | "VANDALISM"
  | "NOISE" | "FIRE_HAZARD" | "OTHER";
export type IncidentStatus = "NEW" | "UNDER_REVIEW" | "RESOLVED";
EOF
grep -q '"./incident"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./incident";' >> packages/shared/src/index.ts

# ── DTOs ──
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

# ── Service ──
cat > apps/api/src/incidents/incidents.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { CreateIncidentDto } from "./dto/create-incident.dto";
import { UpdateIncidentDto } from "./dto/update-incident.dto";
import { ShareAsAlertDto } from "./dto/share-as-alert.dto";

@Injectable()
export class IncidentsService {
  constructor(
    private gateway: VisitsGateway,
    private notify: NotificationsService,
    private audit: AuditService
  ) {}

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
    const incident = await withTenant(estateId, (tx) =>
      tx.incident.create({
        data: {
          estateId, category: dto.category as any, description: dto.description,
          media: (dto.media ?? []) as any, location: (dto.location ?? null) as any,
          reporterId: anonymous ? null : userId, status: "NEW"
        }
      })
    );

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

    await this.audit.log({
      estateId, actorId: anonymous ? null : userId, actorRole: role,
      action: "INCIDENT_CREATED", entityType: "Incident", entityId: incident.id,
      after: { category: dto.category, anonymous }, ip
    });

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
    const after = await withTenant(estateId, (tx) =>
      tx.incident.update({
        where: { id: incidentId },
        data: { status: dto.status ? (dto.status as any) : undefined, adminNotes: dto.adminNotes ?? undefined }
      })
    );
    const staffIds = await this.getStaffIds(estateId);
    for (const sid of staffIds) this.gateway.emitToUser(sid, "incident:updated", { incidentId, status: after.status });
    await this.audit.log({
      estateId, actorId: userId, actorRole: "ESTATE_ADMIN",
      action: "INCIDENT_UPDATED", entityType: "Incident", entityId: incidentId,
      before: { status: before.status, adminNotes: before.adminNotes },
      after: { status: after.status, adminNotes: after.adminNotes }, ip
    });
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

    const notice = await withTenant(estateId, (tx) =>
      tx.notice.create({
        data: { estateId, title, body, priority, audience: { scope: "all" } as any, sentBy: userId }
      })
    );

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

    await this.audit.log({
      estateId, actorId: userId, actorRole: "ESTATE_ADMIN",
      action: "INCIDENT_SHARED_AS_ALERT", entityType: "Incident", entityId: incidentId,
      after: { noticeId: notice.id, priority }, ip
    });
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

# ── Controller ──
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
import { AuditService } from "../common/audit/audit.service";
@Module({
  imports: [VisitsModule],
  controllers: [IncidentsController],
  providers: [IncidentsService, AuditService]
})
export class IncidentsModule {}
EOF

# ── Register ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("IncidentsModule")) {
  src = src.replace(
    'import { AlarmsModule } from "./alarms/alarms.module";',
    'import { AlarmsModule } from "./alarms/alarms.module";\nimport { IncidentsModule } from "./incidents/incidents.module";'
  );
  src = src.replace(
    "UploadsModule, AlarmsModule]",
    "UploadsModule, AlarmsModule, IncidentsModule]"
  );
  fs.writeFileSync(p, src);
}
JS

# ── Tests ──
cat > apps/api/test/m08.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll, afterEach, vi } from "vitest";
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
let estateId: string, otherEstateId: string;
let adminId: string, guardId: string, residentId: string, resident2Id: string, otherAdminId: string;
let unitId: string, unit2Id: string;
let adminToken: string, guardToken: string, residentToken: string, resident2Token: string, otherAdminToken: string;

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
    const a = await tx.estate.create({ data: { name: "M8 A", slug: `m8a-${now}` } });
    const b = await tx.estate.create({ data: { name: "M8 B", slug: `m8b-${now}` } });
    const uA1 = await tx.unit.create({ data: { estateId: a.id, block: "A", label: "1", displayName: "A1" } });
    const uA2 = await tx.unit.create({ data: { estateId: a.id, block: "A", label: "2", displayName: "A2" } });
    const adm = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349666000001", name: "Admin A", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const g = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349666000002", name: "Guard A", role: "GUARD", status: "ACTIVE" } });
    const r1 = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349666000003", name: "Res 1", role: "RESIDENT", status: "ACTIVE" } });
    const r2 = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349666000004", name: "Res 2", role: "RESIDENT", status: "ACTIVE" } });
    const admB = await tx.user.create({ data: { estateId: b.id, phoneE164: "+2349666000099", name: "Admin B", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: a.id, userId: r1.id, unitId: uA1.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    await tx.householdMember.create({ data: { estateId: a.id, userId: r2.id, unitId: uA2.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { a: a.id, b: b.id, uA1: uA1.id, uA2: uA2.id,
             adm: adm.id, g: g.id, r1: r1.id, r2: r2.id, admB: admB.id };
  });
  estateId = c.a; otherEstateId = c.b; unitId = c.uA1; unit2Id = c.uA2;
  adminId = c.adm; guardId = c.g; residentId = c.r1; resident2Id = c.r2; otherAdminId = c.admB;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  guardToken = sign(guardId, estateId, "GUARD");
  residentToken = sign(residentId, estateId, "RESIDENT");
  resident2Token = sign(resident2Id, estateId, "RESIDENT");
  otherAdminToken = sign(otherAdminId, otherEstateId, "ESTATE_ADMIN");
});

afterEach(() => vi.restoreAllMocks());
afterAll(async () => {
  await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    await tx.estate.deleteMany({ where: { id: { in: [estateId, otherEstateId] } } });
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
  it("resident reports with photo + location", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "SUSPICIOUS_PERSON",
              description: "Man loitering near transformer",
              media: [{ url: "https://x.y/p.jpg", type: "image" }],
              location: { lat: 6.4474, lng: 3.4702, label: "Near transformer" },
              unitId }).expect(201);
    expect(r.body.status).toBe("NEW");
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
  it("guard reports (never anonymous)", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ category: "VANDALISM", description: "Broken gate barrier", anonymous: true }).expect(201);
    expect(r.body.anonymous).toBe(false);
    expect(r.body.reporterId).toBe(guardId);
  });
  it("rejects invalid category", async () => {
    await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "ALIENS", description: "Just visiting" }).expect(400);
  });
  it("rejects short description", async () => {
    await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "OTHER", description: "a" }).expect(400);
  });
  it("rejects other unit", async () => {
    await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "OTHER", description: "Test", unitId: unit2Id }).expect(403);
  });
});

describe("M8 / Staff WS broadcast", () => {
  it("guard + admin both receive incident:created", async () => {
    const gSock = await connectSocket(guardToken);
    const aSock = await connectSocket(adminToken);
    try {
      const gEv = waitEvent(gSock, "incident:created", 2000);
      const aEv = waitEvent(aSock, "incident:created", 2000);
      const r = await request(app.getHttpServer()).post("/api/v1/incidents")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ category: "THEFT", description: "Bike stolen" }).expect(201);
      expect((await gEv).incidentId).toBe(r.body.id);
      expect((await aEv).incidentId).toBe(r.body.id);
    } finally { gSock.disconnect(); aSock.disconnect(); }
  });
});

describe("M8 / List + RBAC", () => {
  it("admin lists all", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/incidents")
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(r.body.total).toBeGreaterThanOrEqual(3);
    expect(r.body.data.every((i: any) => i.estateId === estateId)).toBe(true);
  });
  it("resident sees only own non-anonymous", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    expect(r.body.data.every((i: any) => i.reporterId === residentId)).toBe(true);
    expect(r.body.data.some((i: any) => i.anonymous)).toBe(false);
  });
  it("resident2 sees zero", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/incidents")
      .set("Authorization", `Bearer ${resident2Token}`).expect(200);
    expect(r.body.data.length).toBe(0);
  });
  it("cross-tenant admin sees only own", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/incidents")
      .set("Authorization", `Bearer ${otherAdminToken}`).expect(200);
    expect(r.body.data.every((i: any) => i.estateId === otherEstateId)).toBe(true);
  });
  it("filter by status", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/incidents?status=NEW")
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(r.body.data.every((i: any) => i.status === "NEW")).toBe(true);
  });
  it("filter by category", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/incidents?category=THEFT")
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(r.body.data.every((i: any) => i.category === "THEFT")).toBe(true);
  });
  it("resident gets 403 on other's incident", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${resident2Token}`)
      .send({ category: "OTHER", description: "Something" }).expect(201);
    await request(app.getHttpServer()).get(`/api/v1/incidents/${r.body.id}`)
      .set("Authorization", `Bearer ${residentToken}`).expect(403);
  });
});

describe("M8 / Admin workflow", () => {
  let id: string;
  beforeAll(async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "FIRE_HAZARD", description: "Blocked exit" }).expect(201);
    id = r.body.id;
  });
  it("NEW → UNDER_REVIEW", async () => {
    const r = await request(app.getHttpServer()).patch(`/api/v1/incidents/${id}`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ status: "UNDER_REVIEW", adminNotes: "Investigating" }).expect(200);
    expect(r.body.status).toBe("UNDER_REVIEW");
  });
  it("UNDER_REVIEW → RESOLVED", async () => {
    const r = await request(app.getHttpServer()).patch(`/api/v1/incidents/${id}`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ status: "RESOLVED" }).expect(200);
    expect(r.body.status).toBe("RESOLVED");
  });
  it("cannot reopen resolved", async () => {
    await request(app.getHttpServer()).patch(`/api/v1/incidents/${id}`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ status: "UNDER_REVIEW" }).expect(400);
  });
  it("resident cannot update", async () => {
    await request(app.getHttpServer()).patch(`/api/v1/incidents/${id}`)
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ status: "RESOLVED" }).expect(403);
  });
});

describe("M8 / Share as alert", () => {
  it("creates notice + WS broadcast", async () => {
    const s = await connectSocket(residentToken);
    try {
      const r = await request(app.getHttpServer()).post("/api/v1/incidents")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ category: "SUSPICIOUS_VEHICLE", description: "Black SUV idling" }).expect(201);
      const ev = waitEvent(s, "notice:new", 2000);
      const share = await request(app.getHttpServer()).post(`/api/v1/incidents/${r.body.id}/share-as-alert`)
        .set("Authorization", `Bearer ${adminToken}`)
        .send({ priority: "IMPORTANT" }).expect(201);
      expect((await ev).noticeId).toBe(share.body.notice.id);
    } finally { s.disconnect(); }
  });
  it("resident cannot share", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "OTHER", description: "Random" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/incidents/${r.body.id}/share-as-alert`)
      .set("Authorization", `Bearer ${residentToken}`).send({}).expect(403);
  });
});

describe("M8 / Audit", () => {
  it("records all actions", async () => {
    const logs = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findMany({
        where: { estateId, action: { in: ["INCIDENT_CREATED", "INCIDENT_UPDATED", "INCIDENT_SHARED_AS_ALERT"] } }
      });
    });
    expect(logs.some((l) => l.action === "INCIDENT_CREATED")).toBe(true);
    expect(logs.some((l) => l.action === "INCIDENT_UPDATED")).toBe(true);
    expect(logs.some((l) => l.action === "INCIDENT_SHARED_AS_ALERT")).toBe(true);
  });
  it("anonymous incidents have actorId null", async () => {
    await request(app.getHttpServer()).post("/api/v1/incidents")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ category: "OTHER", description: "Anon incident", anonymous: true }).expect(201);
    const anon = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findFirst({
        where: { estateId, action: "INCIDENT_CREATED", actorId: null }, orderBy: { createdAt: "desc" }
      });
    });
    expect(anon).toBeTruthy();
  });
});
EOF

echo ""
echo "✅ m08.sh applied."
echo ""
echo "Run:"
echo "  pnpm install"
echo "  pnpm --filter @oikusnexus/api exec prisma generate"
echo "  pnpm --filter @oikusnexus/api test"
echo ""
echo "Expect 80 + 18 = 98 green."
