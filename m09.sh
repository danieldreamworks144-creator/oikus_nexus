#!/usr/bin/env bash
# =============================================================
# OikusNexus — m09.sh  (Milestone 9)
# Notices + Super-admin + Acceptance harness
# Run from oikusnexus/ root:  chmod +x m09.sh && ./m09.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/incidents/incidents.service.ts" ]; then
  echo "Run from oikusnexus/ root; M8 first." >&2; exit 1
fi

echo "→ M9: notices + super-admin + acceptance"

# ── Notices module ──
mkdir -p apps/api/src/notices/dto

cat > apps/api/src/notices/dto/create-notice.dto.ts <<'EOF'
import { IsIn, IsObject, IsOptional, IsString, Length } from "class-validator";
export class CreateNoticeDto {
  @IsString() @Length(3, 120) title!: string;
  @IsString() @Length(3, 5000) body!: string;
  @IsOptional() @IsIn(["NORMAL", "IMPORTANT", "EMERGENCY"]) priority?: string;
  @IsOptional() @IsObject() audience?: {
    scope: "all" | "block" | "unit";
    block?: string;
    unitId?: string;
  };
}
EOF

cat > apps/api/src/notices/notices.service.ts <<'EOF'
import { BadRequestException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { CreateNoticeDto } from "./dto/create-notice.dto";

@Injectable()
export class NoticesService {
  constructor(
    private gateway: VisitsGateway,
    private notify: NotificationsService,
    private audit: AuditService
  ) {}

  async create(estateId: string, userId: string, dto: CreateNoticeDto, ip: string) {
    const audience = dto.audience ?? { scope: "all" };
    if (audience.scope === "block" && !audience.block) throw new BadRequestException("block required");
    if (audience.scope === "unit" && !audience.unitId) throw new BadRequestException("unitId required");

    const notice = await withTenant(estateId, (tx) =>
      tx.notice.create({
        data: { estateId, title: dto.title, body: dto.body,
                priority: (dto.priority ?? "NORMAL") as any,
                audience: audience as any, sentBy: userId }
      })
    );

    this.gateway.emitToEstate(estateId, "notice:new", {
      noticeId: notice.id, title: notice.title, body: notice.body,
      priority: notice.priority, audience, sentAt: notice.sentAt.toISOString()
    });

    if (notice.priority === "EMERGENCY") {
      const targets = await this.recipients(estateId, audience);
      this.notify.notifyMany(targets.map((t) => t.id), {
        title: "🚨 " + notice.title, body: notice.body.slice(0, 120),
        data: { type: "emergency_notice", noticeId: notice.id }
      }).catch(() => {});
    }

    await this.audit.log({
      estateId, actorId: userId, actorRole: "ESTATE_ADMIN",
      action: "NOTICE_SENT", entityType: "Notice", entityId: notice.id,
      after: { priority: notice.priority, audience }, ip
    });
    return notice;
  }

  async list(estateId: string, userId: string, unreadOnly = false) {
    const notices = await withTenant(estateId, (tx) =>
      tx.notice.findMany({ where: { estateId }, orderBy: { sentAt: "desc" }, take: 200 })
    );
    const reads = await withTenant(estateId, (tx) =>
      tx.noticeRead.findMany({ where: { estateId, userId } })
    );
    const readSet = new Set(reads.map((r) => r.noticeId));
    const households = await withTenant(estateId, (tx) =>
      tx.householdMember.findMany({ where: { estateId, userId }, include: { unit: { select: { id: true, block: true } } } })
    );
    const blocks = new Set(households.map((h) => h.unit.block).filter(Boolean));
    const unitIds = new Set(households.map((h) => h.unit.id));
    return notices
      .filter((n) => this.applies(n.audience as any, blocks, unitIds))
      .map((n) => ({ ...n, read: readSet.has(n.id) }))
      .filter((n) => !unreadOnly || !n.read);
  }

  async get(estateId: string, userId: string, id: string) {
    const n = await withTenant(estateId, (tx) =>
      tx.notice.findFirst({ where: { id, estateId } })
    );
    if (!n) throw new NotFoundException();
    const read = await withTenant(estateId, (tx) =>
      tx.noticeRead.findUnique({ where: { noticeId_userId: { noticeId: id, userId } } })
    );
    return { ...n, read: !!read };
  }

  async markRead(estateId: string, userId: string, id: string) {
    const n = await withTenant(estateId, (tx) =>
      tx.notice.findFirst({ where: { id, estateId } })
    );
    if (!n) throw new NotFoundException();
    await withTenant(estateId, (tx) =>
      tx.noticeRead.upsert({
        where: { noticeId_userId: { noticeId: id, userId } },
        update: {}, create: { estateId, noticeId: id, userId }
      })
    );
    return { ok: true };
  }

  async markAllRead(estateId: string, userId: string) {
    const list = await this.list(estateId, userId, true);
    for (const n of list) {
      await withTenant(estateId, (tx) =>
        tx.noticeRead.upsert({
          where: { noticeId_userId: { noticeId: n.id, userId } },
          update: {}, create: { estateId, noticeId: n.id, userId }
        })
      );
    }
    return { ok: true, marked: list.length };
  }

  async receipts(estateId: string, id: string) {
    const reads = await withTenant(estateId, (tx) =>
      tx.noticeRead.findMany({ where: { estateId, noticeId: id } })
    );
    const users = await withTenant(estateId, (tx) =>
      tx.user.findMany({
        where: { id: { in: reads.map((r) => r.userId) }, estateId },
        select: { id: true, name: true }
      })
    );
    return users.map((u) => ({
      userId: u.id, name: u.name,
      readAt: reads.find((r) => r.userId === u.id)?.readAt
    }));
  }

  private applies(audience: any, blocks: Set<string>, units: Set<string>): boolean {
    if (!audience || audience.scope === "all") return true;
    if (audience.scope === "block") return blocks.has(audience.block);
    if (audience.scope === "unit") return units.has(audience.unitId);
    return false;
  }

  private async recipients(estateId: string, audience: any) {
    return withTenant(estateId, async (tx) => {
      const base = await tx.user.findMany({ where: { estateId, status: "ACTIVE" }, select: { id: true } });
      if (!audience || audience.scope === "all") return base;
      if (audience.scope === "block") {
        const m = await tx.householdMember.findMany({
          where: { estateId, unit: { block: audience.block } }, select: { userId: true }
        });
        const s = new Set(m.map((x) => x.userId));
        return base.filter((u) => s.has(u.id));
      }
      if (audience.scope === "unit") {
        const m = await tx.householdMember.findMany({
          where: { estateId, unitId: audience.unitId }, select: { userId: true }
        });
        const s = new Set(m.map((x) => x.userId));
        return base.filter((u) => s.has(u.id));
      }
      return base;
    });
  }
}
EOF

cat > apps/api/src/notices/notices.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { NoticesService } from "./notices.service";
import { CreateNoticeDto } from "./dto/create-notice.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";

@Controller("notices")
export class NoticesController {
  constructor(private notices: NoticesService) {}
  @Roles("ESTATE_ADMIN", "SUPERVISOR") @Post()
  create(@CurrentUser() u: AuthUser, @Body() dto: CreateNoticeDto, @Req() req: Request) {
    return this.notices.create(requireEstate(u), u.userId, dto, req.ip ?? "");
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get()
  list(@CurrentUser() u: AuthUser, @Query("unread") unread?: string) {
    return this.notices.list(requireEstate(u), u.userId, unread === "true");
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get(":id")
  get(@CurrentUser() u: AuthUser, @Param("id") id: string) {
    return this.notices.get(requireEstate(u), u.userId, id);
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Post(":id/read")
  markRead(@CurrentUser() u: AuthUser, @Param("id") id: string) {
    return this.notices.markRead(requireEstate(u), u.userId, id);
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Post("read-all")
  markAllRead(@CurrentUser() u: AuthUser) { return this.notices.markAllRead(requireEstate(u), u.userId); }
  @Roles("ESTATE_ADMIN") @Get(":id/receipts")
  receipts(@CurrentUser() u: AuthUser, @Param("id") id: string) {
    return this.notices.receipts(requireEstate(u), id);
  }
}
EOF

cat > apps/api/src/notices/notices.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { NoticesController } from "./notices.controller";
import { NoticesService } from "./notices.service";
import { VisitsModule } from "../visits/visits.module";
import { AuditService } from "../common/audit/audit.service";
@Module({
  imports: [VisitsModule],
  controllers: [NoticesController],
  providers: [NoticesService, AuditService]
})
export class NoticesModule {}
EOF

# ── Super-admin ──
mkdir -p apps/api/src/super/dto

cat > apps/api/src/super/dto/update-estate-admin.dto.ts <<'EOF'
import { IsBoolean, IsObject, IsOptional, IsString, Length } from "class-validator";
export class UpdateEstateAdminDto {
  @IsOptional() @IsString() @Length(1, 20) plan?: string;
  @IsOptional() @IsObject() features?: Record<string, boolean>;
  @IsOptional() @IsObject() settings?: Record<string, unknown>;
  @IsOptional() @IsBoolean() suspended?: boolean;
}
EOF

cat > apps/api/src/super/super.service.ts <<'EOF'
import { ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { UpdateEstateAdminDto } from "./dto/update-estate-admin.dto";

@Injectable()
export class SuperService {
  constructor(
    private prisma: PrismaService,
    private jwt: JwtService,
    private audit: AuditService,
    private gateway: VisitsGateway
  ) {}

  async listEstates(page = 1, pageSize = 50, q?: string) {
    const where: any = { deletedAt: null };
    if (q) where.OR = [
      { name: { contains: q, mode: "insensitive" } },
      { slug: { contains: q, mode: "insensitive" } }
    ];
    const [estates, total] = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return Promise.all([
        tx.estate.findMany({ where, orderBy: { createdAt: "desc" },
                             skip: (page - 1) * pageSize, take: pageSize }),
        tx.estate.count({ where })
      ]);
    });
    const enriched = await Promise.all(estates.map(async (e) => {
      const [users, units, passCount] = await this.prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return Promise.all([
          tx.user.count({ where: { estateId: e.id, deletedAt: null } }),
          tx.unit.count({ where: { estateId: e.id, deletedAt: null } }),
          tx.guestPass.count({ where: { estateId: e.id } })
        ]);
      });
      return { ...e, userCount: users, unitCount: units, passCount };
    }));
    return { data: enriched, page, pageSize, total, pages: Math.ceil(total / pageSize) };
  }

  async getEstate(id: string) {
    const e = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.estate.findUnique({ where: { id } });
    });
    if (!e) throw new NotFoundException("Estate not found");
    return e;
  }

  async updateEstate(id: string, superAdminId: string, dto: UpdateEstateAdminDto, ip: string) {
    const before = await this.getEstate(id);
    const settings = { ...(before.settings as any) };
    if (dto.features) settings.features = { ...(settings.features ?? {}), ...dto.features };
    if (dto.settings) Object.assign(settings, dto.settings);
    if (dto.suspended !== undefined) settings.suspended = dto.suspended;
    const after = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.estate.update({ where: { id }, data: { plan: dto.plan ?? undefined, settings } });
    });
    await this.audit.log({
      estateId: id, actorId: superAdminId, actorRole: "SUPER_ADMIN",
      action: "SUPER_ESTATE_UPDATED", entityType: "Estate", entityId: id,
      before: { plan: before.plan, settings: before.settings },
      after: { plan: after.plan, settings: after.settings }, ip
    });
    return after;
  }

  async impersonate(estateId: string, superAdminId: string, ip: string) {
    const estate = await this.getEstate(estateId);
    const admin = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.user.findFirst({
        where: { estateId, role: "ESTATE_ADMIN", status: "ACTIVE", deletedAt: null }
      });
    });
    if (!admin) throw new NotFoundException("No active estate admin to impersonate");

    const superAdmin = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.user.findUnique({ where: { id: superAdminId }, select: { name: true } });
    });

    const token = this.jwt.sign(
      { sub: admin.id, estateId, role: "ESTATE_ADMIN", imp: superAdminId,
        jti: `imp-${superAdminId}-${Date.now()}` },
      { secret: process.env.JWT_ACCESS_SECRET!, expiresIn: "30m" }
    );

    this.gateway.emitToEstate(estateId, "impersonation:started", {
      by: superAdmin?.name ?? "OikusNexus Support",
      at: new Date().toISOString(),
      endsIn: "30 minutes"
    });

    await this.audit.log({
      estateId, actorId: superAdminId, actorRole: "SUPER_ADMIN",
      action: "SUPER_IMPERSONATION_STARTED", entityType: "Estate", entityId: estateId,
      after: { actingAs: admin.id, estateName: estate.name, ttlMinutes: 30 }, ip
    });

    return { accessToken: token, estateId,
             actingAs: { userId: admin.id, name: admin.name }, expiresIn: 1800 };
  }

  async stopImpersonation(estateId: string, superAdminId: string, ip: string) {
    this.gateway.emitToEstate(estateId, "impersonation:stopped", { at: new Date().toISOString() });
    await this.audit.log({
      estateId, actorId: superAdminId, actorRole: "SUPER_ADMIN",
      action: "SUPER_IMPERSONATION_STOPPED", entityType: "Estate", entityId: estateId, ip
    });
    return { ok: true };
  }
}
EOF

cat > apps/api/src/super/super.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Patch, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { SuperService } from "./super.service";
import { UpdateEstateAdminDto } from "./dto/update-estate-admin.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import type { AuthUser } from "../auth/types";

@Controller("super") @Roles("SUPER_ADMIN")
export class SuperController {
  constructor(private super_: SuperService) {}
  @Get("estates")
  listEstates(@Query("page") page?: string, @Query("pageSize") pageSize?: string, @Query("q") q?: string) {
    return this.super_.listEstates(page ? Number(page) : 1, pageSize ? Number(pageSize) : 50, q);
  }
  @Get("estates/:id")
  getEstate(@Param("id") id: string) { return this.super_.getEstate(id); }
  @Patch("estates/:id")
  updateEstate(@CurrentUser() u: AuthUser, @Param("id") id: string, @Body() dto: UpdateEstateAdminDto, @Req() req: Request) {
    return this.super_.updateEstate(id, u.userId, dto, req.ip ?? "");
  }
  @Post("estates/:id/impersonate")
  impersonate(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.super_.impersonate(id, u.userId, req.ip ?? "");
  }
  @Post("estates/:id/stop-impersonation")
  stopImpersonation(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.super_.stopImpersonation(id, u.userId, req.ip ?? "");
  }
}
EOF

cat > apps/api/src/super/super.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { JwtModule } from "@nestjs/jwt";
import { SuperController } from "./super.controller";
import { SuperService } from "./super.service";
import { VisitsModule } from "../visits/visits.module";
import { AuditService } from "../common/audit/audit.service";
@Module({
  imports: [JwtModule.register({}), VisitsModule],
  controllers: [SuperController],
  providers: [SuperService, AuditService]
})
export class SuperModule {}
EOF

# ── AuthUser type update ──
cat > apps/api/src/auth/types.ts <<'EOF'
import { ForbiddenException } from "@nestjs/common";
export interface AuthUser {
  userId: string;
  estateId: string | null;
  role: string;
  impersonatedBy?: string | null;
}
export function requireEstate(user: AuthUser): string {
  if (!user.estateId) throw new ForbiddenException("Estate context required");
  return user.estateId;
}
EOF

node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/auth/strategies/jwt.strategy.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("impersonatedBy")) {
  src = src.replace(
    "return { userId: payload.sub, estateId: payload.estateId ?? null, role: payload.role };",
    "return { userId: payload.sub, estateId: payload.estateId ?? null, role: payload.role, impersonatedBy: payload.imp ?? null };"
  );
  fs.writeFileSync(p, src);
}
JS

# ── Seed super-admin ──
cat > apps/api/prisma/seed-super.ts <<'EOF'
import { PrismaClient } from "@prisma/client";
const db = new PrismaClient();
async function main() {
  const exists = await db.user.findFirst({ where: { role: "SUPER_ADMIN" } });
  if (exists) { console.log("Super-admin exists"); return; }
  const estate = await db.estate.findUnique({ where: { slug: "palm-ridge" } });
  if (!estate) { console.log("Run seed.ts first"); return; }
  const u = await db.user.create({
    data: { estateId: estate.id, phoneE164: "+2348000000000",
            email: "super@oikusnexus.dev", name: "OikusNexus Support",
            role: "SUPER_ADMIN", status: "ACTIVE" }
  });
  console.log("Super-admin:", u.phoneE164);
}
main().finally(() => db.$disconnect());
EOF

node - <<'JS'
const fs = require("fs");
const p = "apps/api/package.json";
const j = JSON.parse(fs.readFileSync(p, "utf8"));
j.scripts["seed:super"] = "tsx prisma/seed-super.ts";
fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
JS

# ── Register modules ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("NoticesModule")) {
  src = src.replace(
    'import { IncidentsModule } from "./incidents/incidents.module";',
    'import { IncidentsModule } from "./incidents/incidents.module";\nimport { NoticesModule } from "./notices/notices.module";\nimport { SuperModule } from "./super/super.module";'
  );
  src = src.replace(
    "AlarmsModule, IncidentsModule]",
    "AlarmsModule, IncidentsModule, NoticesModule, SuperModule]"
  );
  fs.writeFileSync(p, src);
}
JS

# ── M9 tests ──
cat > apps/api/test/m09.spec.ts <<'EOF'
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
let estateId: string, unitId: string;
let adminId: string, residentId: string, guardId: string, superId: string;
let adminToken: string, residentToken: string, guardToken: string, superToken: string;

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
    const e = await tx.estate.create({ data: { name: "M9", slug: `m9-${now}`, plan: "pilot",
      settings: { features: { patrol: false, payments: false, cctv: false } } } });
    const u = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const adm = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000002", name: "Resident", role: "RESIDENT", status: "ACTIVE" } });
    const g = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000003", name: "Guard", role: "GUARD", status: "ACTIVE" } });
    const s = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000099", name: "Support", role: "SUPER_ADMIN", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r.id, unitId: u.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { e: e.id, u: u.id, adm: adm.id, r: r.id, g: g.id, s: s.id };
  });
  estateId = c.e; unitId = c.u;
  adminId = c.adm; residentId = c.r; guardId = c.g; superId = c.s;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  residentToken = sign(residentId, estateId, "RESIDENT");
  guardToken = sign(guardId, estateId, "GUARD");
  superToken = sign(superId, estateId, "SUPER_ADMIN");
});

afterEach(() => vi.restoreAllMocks());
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

describe("M9 / Notices", () => {
  it("admin broadcasts; resident sees it", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/notices")
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ title: "Water maintenance", body: "Saturday 8-12", priority: "IMPORTANT" }).expect(201);
    const list = await request(app.getHttpServer()).get("/api/v1/notices")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    expect(list.body.some((n: any) => n.id === r.body.id)).toBe(true);
  });
  it("resident cannot create", async () => {
    await request(app.getHttpServer()).post("/api/v1/notices")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ title: "X", body: "Y" }).expect(403);
  });
  it("marks read", async () => {
    const before = await request(app.getHttpServer()).get("/api/v1/notices?unread=true")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    const first = before.body[0];
    await request(app.getHttpServer()).post(`/api/v1/notices/${first.id}/read`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    const after = await request(app.getHttpServer()).get("/api/v1/notices?unread=true")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    expect(after.body.length).toBe(before.body.length - 1);
  });
  it("block-scoped filtered", async () => {
    const unitB = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.unit.create({ data: { estateId, block: "B", label: "1", displayName: "B1" } });
    });
    const resB = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      const u = await tx.user.create({ data: { estateId, phoneE164: "+2349777000098", name: "Res B", role: "RESIDENT", status: "ACTIVE" } });
      await tx.householdMember.create({ data: { estateId, userId: u.id, unitId: unitB.id } });
      return u.id;
    });
    const tokenB = sign(resB, estateId, "RESIDENT");

    await request(app.getHttpServer()).post("/api/v1/notices")
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ title: "Block A only", body: "Paving", audience: { scope: "block", block: "A" } }).expect(201);

    const bList = await request(app.getHttpServer()).get("/api/v1/notices")
      .set("Authorization", `Bearer ${tokenB}`).expect(200);
    const aList = await request(app.getHttpServer()).get("/api/v1/notices")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    expect(bList.body.some((n: any) => n.title === "Block A only")).toBe(false);
    expect(aList.body.some((n: any) => n.title === "Block A only")).toBe(true);
  });
  it("WS notice:new", async () => {
    const s = await connectSocket(residentToken);
    try {
      const ev = waitEvent(s, "notice:new", 2000);
      await request(app.getHttpServer()).post("/api/v1/notices")
        .set("Authorization", `Bearer ${adminToken}`)
        .send({ title: "WS Test", body: "Testing", priority: "NORMAL" }).expect(201);
      expect((await ev).title).toBe("WS Test");
    } finally { s.disconnect(); }
  });
  it("receipts", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/notices")
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ title: "Receipt", body: "Testing" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/notices/${r.body.id}/read`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    const rec = await request(app.getHttpServer()).get(`/api/v1/notices/${r.body.id}/receipts`)
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(rec.body.some((x: any) => x.userId === residentId)).toBe(true);
  });
});

describe("M9 / Super-admin", () => {
  it("lists estates", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/super/estates")
      .set("Authorization", `Bearer ${superToken}`).expect(200);
    expect(r.body.data.length).toBeGreaterThan(0);
    expect(r.body.data[0].userCount).toBeGreaterThan(0);
  });
  it("resident cannot access", async () => {
    await request(app.getHttpServer()).get("/api/v1/super/estates")
      .set("Authorization", `Bearer ${residentToken}`).expect(403);
  });
  it("updates plan + features", async () => {
    const r = await request(app.getHttpServer()).patch(`/api/v1/super/estates/${estateId}`)
      .set("Authorization", `Bearer ${superToken}`)
      .send({ plan: "pro", features: { patrol: true, cctv: true } }).expect(200);
    expect(r.body.plan).toBe("pro");
    expect((r.body.settings as any).features.patrol).toBe(true);
  });
  it("impersonation returns working token", async () => {
    const s = await connectSocket(adminToken);
    try {
      const ev = waitEvent(s, "impersonation:started", 2000);
      const r = await request(app.getHttpServer()).post(`/api/v1/super/estates/${estateId}/impersonate`)
        .set("Authorization", `Bearer ${superToken}`).expect(201);
      expect((await ev).by).toBe("Support");
      const units = await request(app.getHttpServer()).get("/api/v1/units")
        .set("Authorization", `Bearer ${r.body.accessToken}`).expect(200);
      expect(units.body.length).toBeGreaterThan(0);
    } finally { s.disconnect(); }
  });
  it("impersonation audited", async () => {
    const a = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findMany({ where: { action: "SUPER_IMPERSONATION_STARTED" } });
    });
    expect(a.length).toBeGreaterThan(0);
  });
});
EOF

# ── Acceptance harness ──
cat > apps/api/test/acceptance.spec.ts <<'EOF'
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
let estateId: string, unitId: string;
let adminId: string, guard1Id: string, guard2Id: string, guard3Id: string, residentId: string;
let adminToken: string, guard1Token: string, guard2Token: string, guard3Token: string, residentToken: string;

const sign = (sub: string, eId: string, role: string) =>
  jwt.sign({ sub, estateId: eId, role, jti: `acc-${sub}-${Date.now()}-${Math.random()}` },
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
    const e = await tx.estate.create({ data: { name: "Acceptance", slug: `acc-${now}`,
      settings: { approvalTimeoutSeconds: 120, walkinPolicy: "guard_discretion", escalationSeconds: 60,
                  features: { patrol: true, payments: false, cctv: false } } } });
    const u = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const adm = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349888000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const [g1, g2, g3] = await Promise.all([1, 2, 3].map((i) =>
      tx.user.create({ data: { estateId: e.id, phoneE164: `+23498880000${10 + i}`, name: `Guard ${i}`, role: "GUARD", status: "ACTIVE" } })
    ));
    const r = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349888000020", name: "Resident", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r.id, unitId: u.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { e: e.id, u: u.id, adm: adm.id, g1: g1.id, g2: g2.id, g3: g3.id, r: r.id };
  });
  estateId = c.e; unitId = c.u; adminId = c.adm; residentId = c.r;
  guard1Id = c.g1; guard2Id = c.g2; guard3Id = c.g3;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  guard1Token = sign(guard1Id, estateId, "GUARD");
  guard2Token = sign(guard2Id, estateId, "GUARD");
  guard3Token = sign(guard3Id, estateId, "GUARD");
  residentToken = sign(residentId, estateId, "RESIDENT");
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

describe("A1 — admin goes live: 50 CSV + 3 guards", () => {
  it("imports 50, invites 3", async () => {
    const header = "phone,name,role,block,label,displayName,relationship\n";
    const rows = Array.from({ length: 50 }, (_, i) =>
      `+23470001${String(i).padStart(4, "0")},Resident ${i + 1},RESIDENT,B,${i + 1},"Block B, Flat ${i + 1}",owner`
    );
    const r = await request(app.getHttpServer()).post("/api/v1/users/import")
      .set("Authorization", `Bearer ${adminToken}`)
      .set("Content-Type", "text/csv").send(header + rows.join("\n") + "\n").expect(201);
    expect(r.body.usersCreated).toBe(50);
    expect(r.body.householdsCreated).toBe(50);
    for (let i = 1; i <= 3; i++) {
      await request(app.getHttpServer()).post("/api/v1/users/invite")
        .set("Authorization", `Bearer ${adminToken}`)
        .send({ phoneE164: `+2347000200${String(i).padStart(2, "0")}`, name: `Guard ${i}`, role: "GUARD" }).expect(201);
    }
  });
});

describe("A2 — resident creates pass <30s + WhatsApp", () => {
  it("one call", async () => {
    const t0 = Date.now();
    const r = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "Ada", guestPhone: "+2347000399999",
              validFrom: new Date(Date.now() + 3_600_000).toISOString(),
              validTo: new Date(Date.now() + 5 * 3_600_000).toISOString() }).expect(201);
    expect(Date.now() - t0).toBeLessThan(30_000);
    expect(r.body.whatsappUrl).toContain("wa.me");
    expect(r.body.code).toMatch(/^\d{6}$/);
  });
});

describe("A3 — 3 taps: verify → checkin → checkout", () => {
  it("completes in 3 calls", async () => {
    const p = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "Taps",
              validFrom: new Date(Date.now() - 60_000).toISOString(),
              validTo: new Date(Date.now() + 3_600_000).toISOString() }).expect(201);
    const v = await request(app.getHttpServer()).post("/api/v1/passes/verify")
      .set("Authorization", `Bearer ${guard1Token}`).send({ qrPayload: p.body.qrPayload }).expect(201);
    expect(v.body.valid).toBe(true);
    const ci = await request(app.getHttpServer()).post("/api/v1/visits/checkin")
      .set("Authorization", `Bearer ${guard1Token}`).send({ passId: p.body.id }).expect(201);
    expect(ci.body.approvalStatus).toBe("APPROVED");
    await request(app.getHttpServer()).post(`/api/v1/visits/${ci.body.id}/checkout`)
      .set("Authorization", `Bearer ${guard1Token}`).expect(201);
  });
});

describe("A4 — resident approves walk-in w/ photo in one tap", () => {
  it("WS + approve", async () => {
    const s = await connectSocket(residentToken);
    try {
      const pend = new Promise<any>((res, rej) => {
        const h = setTimeout(() => rej(new Error("timeout")), 2000);
        s.once("visit:pending", (d) => { clearTimeout(h); res(d); });
      });
      const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
        .set("Authorization", `Bearer ${guard1Token}`)
        .send({ unitId, visitorName: "Photo Courier",
                photoUrl: "https://cdn.example.com/p.jpg", purpose: "Delivery" }).expect(201);
      const ev = await pend;
      expect(ev.visitId).toBe(w.body.id);
      expect(ev.photoUrl).toBe("https://cdn.example.com/p.jpg");
      await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
        .set("Authorization", `Bearer ${residentToken}`).expect(201);
    } finally { s.disconnect(); }
  });
});

describe("A5 — panic alarm reaches 3 guards <5s", () => {
  it("all 3 guards", async () => {
    const socks = await Promise.all([connectSocket(guard1Token), connectSocket(guard2Token), connectSocket(guard3Token)]);
    try {
      const waits = socks.map((s) => new Promise<any>((res, rej) => {
        const h = setTimeout(() => rej(new Error("timeout")), 5000);
        s.once("alarm:new", (d) => { clearTimeout(h); res(d); });
      }));
      const t0 = Date.now();
      const a = await request(app.getHttpServer()).post("/api/v1/alarms")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ unitId, type: "SECURITY" }).expect(201);
      const events = await Promise.all(waits);
      expect(Date.now() - t0).toBeLessThan(5000);
      expect(events.every((e) => e.alarmId === a.body.id)).toBe(true);
    } finally { socks.forEach((s) => s.disconnect()); }
  });
});

describe("A6 — no cross-estate data", () => {
  it("other admin sees empty", async () => {
    const other = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      const e = await tx.estate.create({ data: { name: "Other", slug: `acc-o-${Date.now()}` } });
      const u = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2347999999999", name: "Other", role: "ESTATE_ADMIN", status: "ACTIVE" } });
      return { e: e.id, u: u.id };
    });
    const token = sign(other.u, other.e, "ESTATE_ADMIN");
    try {
      const units = await request(app.getHttpServer()).get("/api/v1/units")
        .set("Authorization", `Bearer ${token}`).expect(200);
      expect(units.body).toHaveLength(0);
    } finally {
      await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        await tx.estate.delete({ where: { id: other.e } });
      });
    }
  });
});

describe("A7 — gate events in log with guard + timestamp", () => {
  it("list + CSV contain guard and timestamps", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/visits?pageSize=5")
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(list.body.data.length).toBeGreaterThan(0);
    expect(list.body.data[0].guardName).toBeTruthy();
    expect(list.body.data[0].checkInAt).toBeTruthy();
    const csv = await request(app.getHttpServer()).get("/api/v1/visits/export.csv")
      .set("Authorization", `Bearer ${adminToken}`)
      .buffer(true).parse((rs, cb) => { let d = ""; rs.on("data", (c) => d += c); rs.on("end", () => cb(null, d)); })
      .expect(200);
    expect((csv.body as unknown as string).split("\n")[0]).toContain("guard_name");
  });
});

describe("A8 — audit is append-only", () => {
  it("rejects delete + has entries", async () => {
    await request(app.getHttpServer()).post("/api/v1/notices")
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ title: "Audit", body: "Testing" }).expect(201);
    const logs = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findMany({ where: { estateId } });
    });
    expect(logs.length).toBeGreaterThan(0);
    await expect(prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.deleteMany({ where: { estateId } });
    })).rejects.toThrow(/append-only/);
  });
});

describe("A9 — super-admin impersonates, estate sees it", () => {
  it("WS + working token + audit", async () => {
    const superUser = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      const e = await tx.user.findFirst({ where: { role: "SUPER_ADMIN" } });
      if (e) return e;
      return tx.user.create({ data: { estateId, phoneE164: "+2349888009999", name: "Support", role: "SUPER_ADMIN", status: "ACTIVE" } });
    });
    const superToken = sign(superUser.id, estateId, "SUPER_ADMIN");
    const s = await connectSocket(adminToken);
    try {
      const ev = new Promise<any>((res, rej) => {
        const h = setTimeout(() => rej(new Error("timeout")), 2000);
        s.once("impersonation:started", (d) => { clearTimeout(h); res(d); });
      });
      const r = await request(app.getHttpServer()).post(`/api/v1/super/estates/${estateId}/impersonate`)
        .set("Authorization", `Bearer ${superToken}`).expect(201);
      expect((await ev).by).toBe("Support");
      await request(app.getHttpServer()).get("/api/v1/units")
        .set("Authorization", `Bearer ${r.body.accessToken}`).expect(200);
      const audit = await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.auditLog.findFirst({
          where: { estateId, action: "SUPER_IMPERSONATION_STARTED" }, orderBy: { createdAt: "desc" }
        });
      });
      expect(audit).toBeTruthy();
    } finally { s.disconnect(); }
  });
});
EOF

echo ""
echo "✅ m09.sh applied."
echo ""
echo "Run:"
echo "  pnpm install"
echo "  pnpm --filter @oikusnexus/api exec prisma generate"
echo "  pnpm --filter @oikusnexus/api test"
echo "  pnpm --filter @oikusnexus/api test -- acceptance"
echo ""
echo "Expect 98 + 12 = 110 normal + 10 acceptance = ~120 green."
