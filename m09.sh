#!/usr/bin/env bash
# =============================================================
# OikusNexus — m09.sh  (Milestone 9, corrected)
# Notices + Super-admin + Acceptance harness
# Fixes:
#   - notices.service.ts: Set<string> built with a type-narrowing
#     predicate, not .filter(Boolean) (which doesn't narrow in TS).
#   - app.module.ts: written wholesale with every module listed.
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/incidents/incidents.service.ts" ]; then
  echo "m08 must be applied first." >&2
  exit 1
fi

echo "→ M9: notices + super-admin"

# ── Notices ──
mkdir -p apps/api/src/notices/dto

cat > apps/api/src/notices/dto/create-notice.dto.ts <<'EOF'
import { IsIn, IsObject, IsOptional, IsString, Length } from "class-validator";
export class CreateNoticeDto {
  @IsString() @Length(3, 120) title!: string;
  @IsString() @Length(3, 5000) body!: string;
  @IsOptional() @IsIn(["NORMAL", "IMPORTANT", "EMERGENCY"]) priority?: string;
  @IsOptional() @IsObject() audience?: { scope: "all" | "block" | "unit"; block?: string; unitId?: string; };
}
EOF

cat > apps/api/src/notices/notices.service.ts <<'EOF'
import { BadRequestException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { CreateNoticeDto } from "./dto/create-notice.dto";

@Injectable()
export class NoticesService {
  constructor(private gateway: VisitsGateway, private notify: NotificationsService) {}

  async create(estateId: string, userId: string, dto: CreateNoticeDto, ip: string) {
    const audience = dto.audience ?? { scope: "all" };
    if (audience.scope === "block" && !audience.block) throw new BadRequestException("block required");
    if (audience.scope === "unit" && !audience.unitId) throw new BadRequestException("unitId required");

    const notice = await withTenant(estateId, async (tx) => {
      const n = await tx.notice.create({
        data: { estateId, title: dto.title, body: dto.body,
                priority: (dto.priority ?? "NORMAL") as any,
                audience: audience as any, sentBy: userId }
      });
      await tx.auditLog.create({
        data: { estateId, actorId: userId, actorRole: "ESTATE_ADMIN",
                action: "NOTICE_SENT", entityType: "Notice", entityId: n.id,
                after: { priority: n.priority, audience }, ip }
      });
      return n;
    });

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
      tx.householdMember.findMany({
        where: { estateId, userId },
        include: { unit: { select: { id: true, block: true } } }
      })
    );

    // THE FIX: type-narrowing predicate instead of `.filter(Boolean)`.
    const blocks = new Set<string>(
      households
        .map((h) => h.unit.block)
        .filter((b): b is string => typeof b === "string" && b.length > 0)
    );
    const unitIds = new Set<string>(households.map((h) => h.unit.id));

    return notices
      .filter((n) => this.applies(n.audience as any, blocks, unitIds))
      .map((n) => ({ ...n, read: readSet.has(n.id) }))
      .filter((n) => !unreadOnly || !n.read);
  }

  async get(estateId: string, userId: string, id: string) {
    const n = await withTenant(estateId, (tx) => tx.notice.findFirst({ where: { id, estateId } }));
    if (!n) throw new NotFoundException();
    const read = await withTenant(estateId, (tx) =>
      tx.noticeRead.findUnique({ where: { noticeId_userId: { noticeId: id, userId } } })
    );
    return { ...n, read: !!read };
  }

  async markRead(estateId: string, userId: string, id: string) {
    const n = await withTenant(estateId, (tx) => tx.notice.findFirst({ where: { id, estateId } }));
    if (!n) throw new NotFoundException();
    await withTenant(estateId, (tx) =>
      tx.noticeRead.upsert({ where: { noticeId_userId: { noticeId: id, userId } },
        update: {}, create: { estateId, noticeId: id, userId } })
    );
    return { ok: true };
  }

  async markAllRead(estateId: string, userId: string) {
    const list = await this.list(estateId, userId, true);
    for (const n of list) {
      await withTenant(estateId, (tx) =>
        tx.noticeRead.upsert({ where: { noticeId_userId: { noticeId: n.id, userId } },
          update: {}, create: { estateId, noticeId: n.id, userId } })
      );
    }
    return { ok: true, marked: list.length };
  }

  async receipts(estateId: string, id: string) {
    const reads = await withTenant(estateId, (tx) =>
      tx.noticeRead.findMany({ where: { estateId, noticeId: id } })
    );
    const users = await withTenant(estateId, (tx) =>
      tx.user.findMany({ where: { id: { in: reads.map((r) => r.userId) }, estateId },
        select: { id: true, name: true } })
    );
    return users.map((u) => ({ userId: u.id, name: u.name,
      readAt: reads.find((r) => r.userId === u.id)?.readAt }));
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
        const m = await tx.householdMember.findMany({ where: { estateId, unit: { block: audience.block } }, select: { userId: true } });
        const s = new Set(m.map((x) => x.userId));
        return base.filter((u) => s.has(u.id));
      }
      if (audience.scope === "unit") {
        const m = await tx.householdMember.findMany({ where: { estateId, unitId: audience.unitId }, select: { userId: true } });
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
@Module({
  imports: [VisitsModule],
  controllers: [NoticesController],
  providers: [NoticesService]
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
import { NotFoundException, Injectable } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import { PrismaService } from "../common/prisma/prisma.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { UpdateEstateAdminDto } from "./dto/update-estate-admin.dto";

@Injectable()
export class SuperService {
  constructor(private prisma: PrismaService, private jwt: JwtService, private gateway: VisitsGateway) {}

  async listEstates(page = 1, pageSize = 50, q?: string) {
    const where: any = { deletedAt: null };
    if (q) where.OR = [
      { name: { contains: q, mode: "insensitive" } },
      { slug: { contains: q, mode: "insensitive" } }
    ];
    const [estates, total] = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return Promise.all([
        tx.estate.findMany({ where, orderBy: { createdAt: "desc" }, skip: (page - 1) * pageSize, take: pageSize }),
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
      const a = await tx.estate.update({ where: { id }, data: { plan: dto.plan ?? undefined, settings } });
      await tx.auditLog.create({
        data: { estateId: id, actorId: superAdminId, actorRole: "SUPER_ADMIN",
                action: "SUPER_ESTATE_UPDATED", entityType: "Estate", entityId: id,
                before: { plan: before.plan, settings: before.settings },
                after: { plan: a.plan, settings: a.settings }, ip }
      });
      return a;
    });
    return after;
  }

  async impersonate(estateId: string, superAdminId: string, ip: string) {
    const estate = await this.getEstate(estateId);
    const admin = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.user.findFirst({ where: { estateId, role: "ESTATE_ADMIN", status: "ACTIVE", deletedAt: null } });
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
    await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      await tx.auditLog.create({
        data: { estateId, actorId: superAdminId, actorRole: "SUPER_ADMIN",
                action: "SUPER_IMPERSONATION_STARTED", entityType: "Estate", entityId: estateId,
                after: { actingAs: admin.id, estateName: estate.name, ttlMinutes: 30 }, ip }
      });
    });
    this.gateway.emitToEstate(estateId, "impersonation:started", {
      by: superAdmin?.name ?? "OikusNexus Support",
      at: new Date().toISOString(), endsIn: "30 minutes"
    });
    return { accessToken: token, estateId, actingAs: { userId: admin.id, name: admin.name }, expiresIn: 1800 };
  }

  async stopImpersonation(estateId: string, superAdminId: string, ip: string) {
    await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      await tx.auditLog.create({
        data: { estateId, actorId: superAdminId, actorRole: "SUPER_ADMIN",
                action: "SUPER_IMPERSONATION_STOPPED", entityType: "Estate", entityId: estateId, ip }
      });
    });
    this.gateway.emitToEstate(estateId, "impersonation:stopped", { at: new Date().toISOString() });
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
@Module({
  imports: [JwtModule.register({}), VisitsModule],
  controllers: [SuperController],
  providers: [SuperService]
})
export class SuperModule {}
EOF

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

# ═════════════════════════════════════════════════════════════
# Full app.module.ts — every module listed
# ═════════════════════════════════════════════════════════════
cat > apps/api/src/app.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { APP_GUARD } from "@nestjs/core";
import { PassportModule } from "@nestjs/passport";

import { AuthModule } from "./auth/auth.module";
import { EstatesModule } from "./estates/estates.module";
import { UnitsModule } from "./units/units.module";
import { UsersModule } from "./users/users.module";
import { HouseholdsModule } from "./households/households.module";
import { MeModule } from "./me/me.module";
import { PassesModule } from "./passes/passes.module";
import { NotificationsModule } from "./notifications/notifications.module";
import { VisitsModule } from "./visits/visits.module";
import { UploadsModule } from "./uploads/uploads.module";
import { AlarmsModule } from "./alarms/alarms.module";
import { IncidentsModule } from "./incidents/incidents.module";
import { NoticesModule } from "./notices/notices.module";
import { SuperModule } from "./super/super.module";

import { JwtAuthGuard } from "./auth/guards/jwt-auth.guard";
import { RolesGuard } from "./auth/guards/roles.guard";

@Module({
  imports: [
    PassportModule.register({ defaultStrategy: "jwt" }),
    NotificationsModule,
    AuthModule,
    EstatesModule,
    UnitsModule,
    UsersModule,
    HouseholdsModule,
    MeModule,
    PassesModule,
    VisitsModule,
    UploadsModule,
    AlarmsModule,
    IncidentsModule,
    NoticesModule,
    SuperModule
  ],
  providers: [
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: RolesGuard }
  ]
})
export class AppModule {}
EOF

# ── M9 tests ──
cat > apps/api/test/m09.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";

let app: INestApplication, prisma: PrismaService, jwt: JwtService;
let estateId: string, unitId: string;
let adminId: string, residentId: string, superId: string;
let adminToken: string, residentToken: string, superToken: string;

const sign = (sub: string, eId: string, role: string) =>
  jwt.sign({ sub, estateId: eId, role, jti: `t-${sub}-${Date.now()}-${Math.random()}` },
           { secret: process.env.JWT_ACCESS_SECRET!, expiresIn: "15m" });

beforeAll(async () => {
  const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
  app = mod.createNestApplication();
  app.setGlobalPrefix("api/v1");
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.init();
  prisma = app.get(PrismaService);
  jwt = app.get(JwtService, { strict: false });
  const now = Date.now();
  const c = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    const e = await tx.estate.create({ data: { name: "M9", slug: `m9-${now}`, plan: "pilot", settings: { features: {} } } });
    const u = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const adm = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000002", name: "Res", role: "RESIDENT", status: "ACTIVE" } });
    const s = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349777000099", name: "Support", role: "SUPER_ADMIN", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r.id, unitId: u.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { e: e.id, u: u.id, adm: adm.id, r: r.id, s: s.id };
  });
  estateId = c.e; unitId = c.u; adminId = c.adm; residentId = c.r; superId = c.s;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  residentToken = sign(residentId, estateId, "RESIDENT");
  superToken = sign(superId, estateId, "SUPER_ADMIN");
});

afterAll(async () => {
  await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    await tx.estate.deleteMany({ where: { id: estateId } });
  });
  await app.close();
});

describe("M9 / Notices", () => {
  it("admin creates + resident sees + audit in tx", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/notices")
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ title: "Water", body: "Saturday", priority: "IMPORTANT" }).expect(201);
    const list = await request(app.getHttpServer()).get("/api/v1/notices")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    expect(list.body.some((n: any) => n.id === r.body.id)).toBe(true);
    const stats = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return {
        notices: await tx.notice.count({ where: { estateId } }),
        audit: await tx.auditLog.count({ where: { estateId, action: "NOTICE_SENT" } })
      };
    });
    expect(stats.audit).toBe(stats.notices);
  });

  it("block-scoped notices only reach that block", async () => {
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
});

describe("M9 / Super-admin", () => {
  it("lists estates", async () => {
    await request(app.getHttpServer()).get("/api/v1/super/estates")
      .set("Authorization", `Bearer ${superToken}`).expect(200);
  });
  it("impersonation", async () => {
    const r = await request(app.getHttpServer()).post(`/api/v1/super/estates/${estateId}/impersonate`)
      .set("Authorization", `Bearer ${superToken}`).expect(201);
    await request(app.getHttpServer()).get("/api/v1/units")
      .set("Authorization", `Bearer ${r.body.accessToken}`).expect(200);
  });
});

describe("M9 / Module registration (regression test)", () => {
  const modules = [
    { path: "/api/v1/units",      name: "units",      method: "get" as const },
    { path: "/api/v1/users",      name: "users",      method: "get" as const },
    { path: "/api/v1/households", name: "households", method: "get" as const },
    { path: "/api/v1/me",         name: "me",         method: "get" as const },
    { path: "/api/v1/passes",     name: "passes",     method: "get" as const },
    { path: "/api/v1/visits",     name: "visits",     method: "get" as const },
    { path: "/api/v1/alarms",     name: "alarms",     method: "get" as const },
    { path: "/api/v1/incidents",  name: "incidents",  method: "get" as const },
    { path: "/api/v1/notices",    name: "notices",    method: "get" as const }
  ];
  for (const m of modules) {
    it(`${m.name} module is registered (401, not 404)`, async () => {
      const res = await request(app.getHttpServer())[m.method](m.path);
      expect(res.status).toBe(401);
    });
  }
});
EOF

echo ""
echo "✅ m09.sh applied. Set<string> narrowed with type predicate."
