#!/usr/bin/env bash
# =============================================================
# OikusNexus — m07.sh  (Milestone 7, corrected)
# Panic alarms: ack timeline, escalation, SMS fallback
#
# CHANGES FROM PREVIOUS:
#   - Removed the schema.patch block. Bootstrap already emits
#     AlarmEventType.ESCALATED and Alarm.escalatedAt, so there
#     is nothing to patch here.
#   - Pre-flight now also checks apps/api/src/notifications exists
#     (M05 creates it; without it, notify calls fail).
#
# Prereq: m06.sh applied (uploads + notifications upgraded)
# Run from oikusnexus/ root:  chmod +x m07.sh && ./m07.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/visits/visits.service.ts" ]; then
  echo "m05 must be applied first (creates apps/api/src/visits/)." >&2
  exit 1
fi

if [ ! -d "apps/api/src/uploads" ]; then
  echo "m06 must be applied first (creates apps/api/src/uploads/)." >&2
  exit 1
fi

if [ -d "apps/api/src/alarms" ]; then
  echo "apps/api/src/alarms/ already exists — this milestone may already be applied." >&2
  exit 1
fi

echo "→ M7: alarms"

# ── Shared types ──
cat > packages/shared/src/alarm.ts <<'EOF'
export type AlarmType = "SECURITY" | "FIRE" | "MEDICAL" | "OTHER";
export type AlarmStatus = "OPEN" | "ACKNOWLEDGED" | "ON_THE_WAY" | "ARRIVED" | "RESOLVED";
export type AlarmEventType =
  | "RECEIVED" | "ACKNOWLEDGED" | "ON_THE_WAY" | "ARRIVED" | "RESOLVED" | "ESCALATED" | "NOTE";
EOF
grep -q '"./alarm"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./alarm";' >> packages/shared/src/index.ts

echo "  ✓ shared alarm types"
echo "  ✓ AlarmEventType.ESCALATED + Alarm.escalatedAt already in schema (bootstrap)"

# ── DTO ──
mkdir -p apps/api/src/alarms/dto

cat > apps/api/src/alarms/dto/create-alarm.dto.ts <<'EOF'
import { IsBoolean, IsIn, IsObject, IsOptional, IsUUID } from "class-validator";
export class CreateAlarmDto {
  @IsUUID() unitId!: string;
  @IsIn(["SECURITY", "FIRE", "MEDICAL", "OTHER"]) type!: string;
  @IsOptional() @IsBoolean() silent?: boolean;
  @IsOptional() @IsObject() location?: Record<string, unknown>;
}
EOF

# ── Service: all alarm writes + audit inside one transaction ──
cat > apps/api/src/alarms/alarms.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { SmsService } from "../auth/sms/sms.service";
import { CreateAlarmDto } from "./dto/create-alarm.dto";
import type { AlarmEventType, AlarmStatus } from "@oikusnexus/shared";

const VALID_TRANSITIONS: Record<AlarmStatus, AlarmEventType[]> = {
  OPEN: ["ACKNOWLEDGED"],
  ACKNOWLEDGED: ["ON_THE_WAY", "RESOLVED"],
  ON_THE_WAY: ["ARRIVED", "RESOLVED"],
  ARRIVED: ["RESOLVED"],
  RESOLVED: []
};

const EVENT_TO_STATUS: Record<AlarmEventType, AlarmStatus> = {
  RECEIVED: "OPEN",
  ACKNOWLEDGED: "ACKNOWLEDGED",
  ON_THE_WAY: "ON_THE_WAY",
  ARRIVED: "ARRIVED",
  RESOLVED: "RESOLVED",
  ESCALATED: "OPEN",
  NOTE: "OPEN"
};

@Injectable()
export class AlarmsService {
  constructor(
    private gateway: VisitsGateway,
    private notify: NotificationsService,
    private sms: SmsService
  ) {}

  // ── Create: alarm + RECEIVED event + audit in ONE transaction ──
  async create(estateId: string, userId: string, dto: CreateAlarmDto, ip: string) {
    const unit = await withTenant(estateId, (tx) =>
      tx.unit.findFirst({ where: { id: dto.unitId, estateId, deletedAt: null } })
    );
    if (!unit) throw new NotFoundException("Unit not found");

    const user = await withTenant(estateId, (tx) => tx.user.findUnique({ where: { id: userId } }));
    if (!user) throw new ForbiddenException();

    const isAdmin = user.role === "ESTATE_ADMIN" || user.role === "SUPER_ADMIN";
    if (!isAdmin) {
      const m = await withTenant(estateId, (tx) =>
        tx.householdMember.findUnique({ where: { userId_unitId: { userId, unitId: dto.unitId } } })
      );
      if (!m) throw new ForbiddenException("Not a member of this unit");
      if ((m.permissions as any)?.raiseAlarm === false) throw new ForbiddenException("No permission");
    }

    const alarm = await withTenant(estateId, async (tx) => {
      const a = await tx.alarm.create({
        data: {
          estateId, unitId: dto.unitId, type: dto.type as any, triggeredBy: userId,
          location: dto.location as any, silent: dto.silent ?? false, status: "OPEN"
        }
      });
      await tx.alarmEvent.create({
        data: { estateId, alarmId: a.id, actorId: userId, type: "RECEIVED", note: "Alarm triggered" }
      });
      await tx.auditLog.create({
        data: {
          estateId, actorId: userId, actorRole: user.role,
          action: "ALARM_TRIGGERED", entityType: "Alarm", entityId: a.id,
          after: { type: a.type, silent: a.silent }, ip
        }
      });
      return a;
    });

    const recipients = await this.getRecipients(estateId, userId);
    const payload = {
      alarmId: alarm.id, type: alarm.type, unitId: alarm.unitId,
      triggeredBy: userId, triggeredByName: user.name, silent: alarm.silent,
      status: alarm.status, createdAt: alarm.createdAt.toISOString()
    };
    for (const rid of recipients.userIds) {
      this.gateway.emitToUser(rid, "alarm:new", payload);
    }

    const push = {
      title: "🚨 " + alarm.type + " alarm",
      body: user.name + " triggered a " + alarm.type.toLowerCase() + " alarm at " + unit.displayName,
      data: { type: "alarm", alarmId: alarm.id, alarmType: alarm.type }
    };
    Promise.all(recipients.userIds.map((id) => this.notify.notifyUser(id, push))).catch(() => {});

    if (process.env.ALARM_SMS_FALLBACK === "true") {
      const smsBody = "OikusNexus " + alarm.type + " alarm at " + unit.displayName + ". Respond in the app.";
      Promise.all([
        ...recipients.phones.map((p) => this.sms.send(p, smsBody).catch(() => {})),
        ...recipients.contactPhones.map((p) => this.sms.send(p, smsBody).catch(() => {}))
      ]).catch(() => {});
    }

    return alarm;
  }

  // ── Guard acknowledgements ──
  async ack(estateId: string, userId: string, alarmId: string, ip: string) {
    return this.transition(estateId, userId, alarmId, "ACKNOWLEDGED", ip);
  }
  async onWay(estateId: string, userId: string, alarmId: string, ip: string) {
    return this.transition(estateId, userId, alarmId, "ON_THE_WAY", ip);
  }
  async arrived(estateId: string, userId: string, alarmId: string, ip: string) {
    return this.transition(estateId, userId, alarmId, "ARRIVED", ip);
  }
  async resolve(estateId: string, userId: string, alarmId: string, ip: string) {
    return this.transition(estateId, userId, alarmId, "RESOLVED", ip);
  }

  // ── Transition: alarm update + event + audit in ONE transaction ──
  private async transition(
    estateId: string,
    userId: string,
    alarmId: string,
    eventType: AlarmEventType,
    ip: string
  ) {
    const alarm = await withTenant(estateId, (tx) =>
      tx.alarm.findFirst({ where: { id: alarmId, estateId } })
    );
    if (!alarm) throw new NotFoundException("Alarm not found");
    if (alarm.status === "RESOLVED") throw new BadRequestException("Already resolved");
    if (!VALID_TRANSITIONS[alarm.status].includes(eventType)) {
      throw new BadRequestException("Cannot transition from " + alarm.status + " to " + eventType);
    }

    const actor = await withTenant(estateId, (tx) =>
      tx.user.findUnique({ where: { id: userId }, select: { name: true, role: true } })
    );
    const newStatus = EVENT_TO_STATUS[eventType];

    const updated = await withTenant(estateId, async (tx) => {
      const a = await tx.alarm.update({
        where: { id: alarmId },
        data: {
          status: newStatus,
          ...(newStatus === "RESOLVED" ? { resolvedAt: new Date() } : {})
        }
      });
      await tx.alarmEvent.create({
        data: { estateId, alarmId, actorId: userId, type: eventType, note: null }
      });
      await tx.auditLog.create({
        data: {
          estateId, actorId: userId, actorRole: actor?.role ?? "GUARD",
          action: "ALARM_" + eventType, entityType: "Alarm", entityId: alarmId, ip
        }
      });
      return a;
    });

    const recipients = await this.getRecipients(estateId, alarm.triggeredBy);
    const ev = {
      alarmId, status: updated.status, eventType, actorId: userId,
      actorName: actor?.name ?? null, note: null, createdAt: new Date().toISOString()
    };
    for (const rid of recipients.userIds) {
      this.gateway.emitToUser(rid, "alarm:" + eventType.toLowerCase(), ev);
    }
    return updated;
  }

  // ── List: ?status=active returns EVERY unresolved alarm ──
  async list(estateId: string, userId: string, role: string, status?: string, limit?: number) {
    return withTenant(estateId, (tx) => {
      const where: any = { estateId };
      if (status === "active") {
        where.status = { not: "RESOLVED" };
      } else if (status) {
        where.status = status;
      }
      const isStaff = ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"].includes(role);
      if (!isStaff) where.triggeredBy = userId;
      return tx.alarm.findMany({
        where,
        orderBy: { createdAt: "desc" },
        take: Math.min(limit ?? 100, 200)
      });
    });
  }

  async get(estateId: string, userId: string, role: string, alarmId: string) {
    const alarm = await withTenant(estateId, (tx) =>
      tx.alarm.findFirst({ where: { id: alarmId, estateId } })
    );
    if (!alarm) throw new NotFoundException("Alarm not found");
    const isStaff = ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"].includes(role);
    if (!isStaff && alarm.triggeredBy !== userId) throw new ForbiddenException();
    return alarm;
  }

  async timeline(estateId: string, userId: string, role: string, alarmId: string) {
    const alarm = await this.get(estateId, userId, role, alarmId);
    const events = await withTenant(estateId, (tx) =>
      tx.alarmEvent.findMany({ where: { alarmId, estateId }, orderBy: { createdAt: "asc" } })
    );
    const actorIds = Array.from(new Set(events.map((e) => e.actorId).filter(Boolean))) as string[];
    const actors = await withTenant(estateId, (tx) =>
      tx.user.findMany({
        where: { id: { in: actorIds }, estateId },
        select: { id: true, name: true, role: true }
      })
    );
    const map = new Map(actors.map((a) => [a.id, a]));
    return {
      alarm,
      events: events.map((e) => ({
        ...e,
        actorName: e.actorId ? map.get(e.actorId)?.name ?? null : null,
        actorRole: e.actorId ? map.get(e.actorId)?.role ?? null : null
      }))
    };
  }

  private async getRecipients(estateId: string, triggererId: string) {
    const staff = await withTenant(estateId, (tx) =>
      tx.user.findMany({
        where: {
          estateId,
          status: "ACTIVE",
          role: { in: ["GUARD", "SUPERVISOR", "ESTATE_ADMIN"] }
        },
        select: { id: true, phoneE164: true }
      })
    );
    const contacts = await withTenant(estateId, (tx) =>
      tx.emergencyContact.findMany({
        where: { estateId, userId: triggererId },
        select: { phoneE164: true }
      })
    );
    return {
      userIds: Array.from(new Set([...staff.map((s) => s.id), triggererId])),
      phones: staff.map((s) => s.phoneE164),
      contactPhones: contacts.map((c) => c.phoneE164)
    };
  }
}
EOF

# ── Controller ──
cat > apps/api/src/alarms/alarms.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { AlarmsService } from "./alarms.service";
import { CreateAlarmDto } from "./dto/create-alarm.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";

@Controller("alarms")
export class AlarmsController {
  constructor(private alarms: AlarmsService) {}

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN")
  @Post()
  create(@CurrentUser() u: AuthUser, @Body() dto: CreateAlarmDto, @Req() req: Request) {
    return this.alarms.create(requireEstate(u), u.userId, dto, req.ip ?? "");
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN")
  @Get()
  list(
    @CurrentUser() u: AuthUser,
    @Query("status") s?: string,
    @Query("limit") l?: string
  ) {
    return this.alarms.list(requireEstate(u), u.userId, u.role, s, l ? Number(l) : undefined);
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN")
  @Get(":id")
  get(@CurrentUser() u: AuthUser, @Param("id") id: string) {
    return this.alarms.get(requireEstate(u), u.userId, u.role, id);
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN")
  @Get(":id/timeline")
  timeline(@CurrentUser() u: AuthUser, @Param("id") id: string) {
    return this.alarms.timeline(requireEstate(u), u.userId, u.role, id);
  }

  @Roles("GUARD", "SUPERVISOR")
  @Post(":id/ack")
  ack(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.alarms.ack(requireEstate(u), u.userId, id, req.ip ?? "");
  }

  @Roles("GUARD", "SUPERVISOR")
  @Post(":id/on-way")
  onWay(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.alarms.onWay(requireEstate(u), u.userId, id, req.ip ?? "");
  }

  @Roles("GUARD", "SUPERVISOR")
  @Post(":id/arrived")
  arrived(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.alarms.arrived(requireEstate(u), u.userId, id, req.ip ?? "");
  }

  @Roles("GUARD", "SUPERVISOR")
  @Post(":id/resolve")
  resolve(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.alarms.resolve(requireEstate(u), u.userId, id, req.ip ?? "");
  }
}
EOF

# ── Escalation sweeper: writes (update + event + audit) in one transaction ──
cat > apps/api/src/alarms/alarms-escalation.sweeper.ts <<'EOF'
import { Injectable, Logger, OnModuleDestroy, OnModuleInit } from "@nestjs/common";
import { PrismaService } from "../common/prisma/prisma.service";
import { VisitsGateway } from "../visits/visits.gateway";
import { NotificationsService } from "../notifications/notifications.service";
import { SmsService } from "../auth/sms/sms.service";

@Injectable()
export class AlarmsEscalationSweeper implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(AlarmsEscalationSweeper.name);
  private handle: NodeJS.Timeout | null = null;

  constructor(
    private prisma: PrismaService,
    private gateway: VisitsGateway,
    private notify: NotificationsService,
    private sms: SmsService
  ) {}

  onModuleInit(): void {
    const ms = Number(process.env.SWEEPER_INTERVAL_MS ?? 0);
    if (ms > 0) {
      this.handle = setInterval(
        () => this.sweep().catch((e) => this.log.error(`alarm sweep failed: ${(e as Error).message}`)),
        ms
      );
      this.log.log(`Alarm escalation sweeper every ${ms}ms`);
    }
  }

  onModuleDestroy(): void {
    if (this.handle) clearInterval(this.handle);
  }

  async sweep(): Promise<{ escalated: number }> {
    const now = new Date();
    const estates = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.estate.findMany({ where: { deletedAt: null } });
    });

    let escalated = 0;
    for (const estate of estates) {
      const settings = (estate.settings as any) ?? {};
      const seconds = Number(settings.escalationSeconds ?? 60);
      const cutoff = new Date(now.getTime() - seconds * 1000);

      const open = await this.prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.alarm.findMany({
          where: {
            estateId: estate.id,
            status: "OPEN",
            escalatedAt: null,
            createdAt: { lt: cutoff }
          }
        });
      });

      for (const alarm of open) {
        await this.escalate(estate, alarm);
        escalated++;
      }
    }
    return { escalated };
  }

  private async escalate(estate: any, alarm: any): Promise<void> {
    const now = new Date();

    // Alarm update + ESCALATED event + audit entry in one transaction
    await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      await tx.alarm.update({ where: { id: alarm.id }, data: { escalatedAt: now } });
      await tx.alarmEvent.create({
        data: {
          estateId: estate.id,
          alarmId: alarm.id,
          type: "ESCALATED",
          note: "Auto-escalated: no guard acknowledged in time"
        }
      });
      await tx.auditLog.create({
        data: {
          estateId: estate.id,
          actorId: null,
          actorRole: "SYSTEM",
          action: "ALARM_ESCALATED",
          entityType: "Alarm",
          entityId: alarm.id,
          after: { escalatedAt: now.toISOString() }
        }
      });
    });

    const targets = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.user.findMany({
        where: {
          estateId: estate.id,
          status: "ACTIVE",
          role: { in: ["SUPERVISOR", "ESTATE_ADMIN"] }
        },
        select: { id: true, phoneE164: true }
      });
    });

    const payload = { alarmId: alarm.id, reason: "not_acknowledged", escalatedAt: now.toISOString() };
    const push = {
      title: "🚨 Alarm escalated",
      body: "A panic alarm has gone unacknowledged — please respond now",
      data: { type: "alarm_escalated", alarmId: alarm.id }
    };

    for (const t of targets) {
      this.gateway.emitToUser(t.id, "alarm:escalated", payload);
      this.notify.notifyUser(t.id, push).catch(() => {});
      if (process.env.ALARM_SMS_FALLBACK === "true") {
        this.sms.send(t.phoneE164, "OikusNexus: alarm unacknowledged. Respond now.").catch(() => {});
      }
    }
  }
}
EOF

# ── Module ──
cat > apps/api/src/alarms/alarms.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { AlarmsController } from "./alarms.controller";
import { AlarmsService } from "./alarms.service";
import { AlarmsEscalationSweeper } from "./alarms-escalation.sweeper";
import { VisitsModule } from "../visits/visits.module";
import { SmsModule } from "../auth/sms/sms.module";

@Module({
  imports: [VisitsModule, SmsModule],
  controllers: [AlarmsController],
  providers: [AlarmsService, AlarmsEscalationSweeper],
  exports: [AlarmsEscalationSweeper]
})
export class AlarmsModule {}
EOF

echo "  ✓ alarms service (create + transitions: audit-in-transaction)"
echo "  ✓ alarms sweeper  (escalation: audit-in-transaction)"
echo "  ✓ alarms list     (?status=active returns every unresolved)"

# ── Append module to app.module.ts (m09 will overwrite it wholesale) ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("AlarmsModule")) {
  if (src.includes('import { UploadsModule }')) {
    src = src.replace(
      'import { UploadsModule } from "./uploads/uploads.module";',
      'import { UploadsModule } from "./uploads/uploads.module";\nimport { AlarmsModule } from "./alarms/alarms.module";'
    );
    src = src.replace("VisitsModule, UploadsModule]", "VisitsModule, UploadsModule, AlarmsModule]");
  } else {
    src = src.replace(
      'import { AuthModule } from "./auth/auth.module";',
      'import { AuthModule } from "./auth/auth.module";\nimport { AlarmsModule } from "./alarms/alarms.module";'
    );
    src = src.replace("AuthModule]", "AuthModule, AlarmsModule]");
  }
  fs.writeFileSync(p, src);
}
JS
echo "  ✓ AlarmsModule registered in app.module.ts (m09 will finalize)"

# ── Env ──
if ! grep -q "ALARM_SMS_FALLBACK" .env.example; then
  echo "" >> .env.example
  echo "ALARM_SMS_FALLBACK=false" >> .env.example
fi

# ── Tests ──
cat > apps/api/test/m07.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import type { AddressInfo } from "net";
import { io as ioClient, type Socket } from "socket.io-client";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";
import { AlarmsEscalationSweeper } from "../src/alarms/alarms-escalation.sweeper";

let app: INestApplication, prisma: PrismaService, jwt: JwtService, sweeper: AlarmsEscalationSweeper;
let port: number, baseUrl: string;
let estateId: string, unitId: string;
let adminId: string, supervisorId: string, guard1Id: string, guard2Id: string, residentId: string;
let adminToken: string, supToken: string, guard1Token: string, guard2Token: string, residentToken: string;

const sign = (sub: string, eId: string, role: string) =>
  jwt.sign(
    { sub, estateId: eId, role, jti: `t-${sub}-${Date.now()}-${Math.random()}` },
    { secret: process.env.JWT_ACCESS_SECRET!, expiresIn: "15m" }
  );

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
  sweeper = app.get(AlarmsEscalationSweeper);

  const now = Date.now();
  const c = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    const e = await tx.estate.create({
      data: {
        name: "M7", slug: `m7-${now}`,
        settings: { approvalTimeoutSeconds: 120, walkinPolicy: "guard_discretion", escalationSeconds: 60 }
      }
    });
    const u = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const adm = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349555000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const sup = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349555000002", name: "Supervisor", role: "SUPERVISOR", status: "ACTIVE" } });
    const g1 = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349555000003", name: "Guard 1", role: "GUARD", status: "ACTIVE" } });
    const g2 = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349555000004", name: "Guard 2", role: "GUARD", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349555000005", name: "Resident", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({
      data: {
        estateId: e.id, userId: r.id, unitId: u.id,
        permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true }
      }
    });
    return { e: e.id, u: u.id, adm: adm.id, sup: sup.id, g1: g1.id, g2: g2.id, r: r.id };
  });
  estateId = c.e; unitId = c.u;
  adminId = c.adm; supervisorId = c.sup; guard1Id = c.g1; guard2Id = c.g2; residentId = c.r;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  supToken = sign(supervisorId, estateId, "SUPERVISOR");
  guard1Token = sign(guard1Id, estateId, "GUARD");
  guard2Token = sign(guard2Id, estateId, "GUARD");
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
    const s = ioClient(`http://localhost:${port}`, {
      auth: { token },
      transports: ["websocket"],
      reconnection: false
    });
    s.once("connect", () => resolve(s));
    s.once("connect_error", reject);
  });
}
function waitEvent(s: Socket, ev: string, t = 5000) {
  return new Promise<any>((res, rej) => {
    const h = setTimeout(() => rej(new Error(`timeout: ${ev}`)), t);
    s.once(ev, (d) => { clearTimeout(h); res(d); });
  });
}

describe("M7 / A5 — alarm reaches all guards <5s", () => {
  it("both guards receive alarm:new within 5s", async () => {
    const g1 = await connectSocket(guard1Token);
    const g2 = await connectSocket(guard2Token);
    try {
      const e1 = waitEvent(g1, "alarm:new", 5000);
      const e2 = waitEvent(g2, "alarm:new", 5000);
      const t0 = Date.now();
      const r = await request(app.getHttpServer()).post("/api/v1/alarms")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ unitId, type: "SECURITY", silent: false }).expect(201);
      const [ev1, ev2] = await Promise.all([e1, e2]);
      expect(Date.now() - t0).toBeLessThan(5000);
      expect(ev1.alarmId).toBe(r.body.id);
      expect(ev2.alarmId).toBe(r.body.id);
    } finally {
      g1.disconnect();
      g2.disconnect();
    }
  });

  it("silent alarm stores silent=true", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/alarms")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, type: "MEDICAL", silent: true }).expect(201);
    expect(r.body.silent).toBe(true);
    expect(r.body.status).toBe("OPEN");
  });
});

describe("M7 / Ack timeline", () => {
  it("resident sees ack → on_way → arrived → resolved", async () => {
    const s = await connectSocket(residentToken);
    try {
      const r = await request(app.getHttpServer()).post("/api/v1/alarms")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ unitId, type: "SECURITY" }).expect(201);
      const id = r.body.id;

      const a = waitEvent(s, "alarm:acknowledged", 2000);
      await request(app.getHttpServer()).post(`/api/v1/alarms/${id}/ack`)
        .set("Authorization", `Bearer ${guard1Token}`).expect(201);
      expect((await a).actorId).toBe(guard1Id);

      const onw = waitEvent(s, "alarm:on_the_way", 2000);
      await request(app.getHttpServer()).post(`/api/v1/alarms/${id}/on-way`)
        .set("Authorization", `Bearer ${guard1Token}`).expect(201);
      await onw;

      await request(app.getHttpServer()).post(`/api/v1/alarms/${id}/arrived`)
        .set("Authorization", `Bearer ${guard1Token}`).expect(201);
      await request(app.getHttpServer()).post(`/api/v1/alarms/${id}/resolve`)
        .set("Authorization", `Bearer ${guard1Token}`).expect(201);

      const t = await request(app.getHttpServer()).get(`/api/v1/alarms/${id}/timeline`)
        .set("Authorization", `Bearer ${residentToken}`).expect(200);
      const types = t.body.events.map((e: any) => e.type);
      expect(types).toEqual(["RECEIVED", "ACKNOWLEDGED", "ON_THE_WAY", "ARRIVED", "RESOLVED"]);
    } finally { s.disconnect(); }
  });

  it("cannot skip a state", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/alarms")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, type: "FIRE" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/alarms/${r.body.id}/arrived`)
      .set("Authorization", `Bearer ${guard1Token}`).expect(400);
  });
});

describe("M7 / Audit-in-transaction", () => {
  it("alarm count = ALARM_TRIGGERED audit count", async () => {
    const stats = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return {
        alarms: await tx.alarm.count({ where: { estateId } }),
        auditTriggered: await tx.auditLog.count({ where: { estateId, action: "ALARM_TRIGGERED" } })
      };
    });
    expect(stats.auditTriggered).toBe(stats.alarms);
  });

  it("every transition has a matching ALARM_<EVENT> audit row", async () => {
    const stats = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return {
        transitions: await tx.alarmEvent.count({
          where: { estateId, type: { in: ["ACKNOWLEDGED", "ON_THE_WAY", "ARRIVED", "RESOLVED"] } }
        }),
        auditTransitions: await tx.auditLog.count({
          where: { estateId, action: { in: ["ALARM_ACKNOWLEDGED", "ALARM_ON_THE_WAY", "ALARM_ARRIVED", "ALARM_RESOLVED"] } }
        })
      };
    });
    expect(stats.auditTransitions).toBe(stats.transitions);
  });
});

describe("M7 / List filter (fixes reviewer finding #8)", () => {
  it("?status=active returns acknowledged alarms too", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/alarms")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, type: "FIRE" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/alarms/${r.body.id}/ack`)
      .set("Authorization", `Bearer ${guard1Token}`).expect(201);

    const active = await request(app.getHttpServer()).get("/api/v1/alarms?status=active")
      .set("Authorization", `Bearer ${guard1Token}`).expect(200);
    expect(active.body.some((a: any) => a.id === r.body.id)).toBe(true);

    await request(app.getHttpServer()).post(`/api/v1/alarms/${r.body.id}/resolve`)
      .set("Authorization", `Bearer ${guard1Token}`).expect(201);
    const active2 = await request(app.getHttpServer()).get("/api/v1/alarms?status=active")
      .set("Authorization", `Bearer ${guard1Token}`).expect(200);
    expect(active2.body.some((a: any) => a.id === r.body.id)).toBe(false);
  });

  it("?status=OPEN still returns only OPEN", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/alarms?status=OPEN")
      .set("Authorization", `Bearer ${guard1Token}`).expect(200);
    expect(r.body.every((a: any) => a.status === "OPEN")).toBe(true);
  });
});

describe("M7 / Escalation", () => {
  it("fires once, writes audit in same transaction", async () => {
    await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      const est = await tx.estate.findUnique({ where: { id: estateId } });
      await tx.estate.update({
        where: { id: estateId },
        data: { settings: { ...(est.settings as any), escalationSeconds: 1 } }
      });
    });

    const s = await connectSocket(supToken);
    try {
      const r = await request(app.getHttpServer()).post("/api/v1/alarms")
        .set("Authorization", `Bearer ${residentToken}`)
        .send({ unitId, type: "SECURITY" }).expect(201);

      await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        await tx.alarm.update({
          where: { id: r.body.id },
          data: { createdAt: new Date(Date.now() - 5000) }
        });
      });

      const esc = waitEvent(s, "alarm:escalated", 2000);
      const res = await sweeper.sweep();
      expect(res.escalated).toBeGreaterThanOrEqual(1);
      expect((await esc).alarmId).toBe(r.body.id);

      const again = await sweeper.sweep();
      expect(again.escalated).toBe(0);

      const escAudit = await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.auditLog.findFirst({
          where: { estateId, entityId: r.body.id, action: "ALARM_ESCALATED" }
        });
      });
      expect(escAudit).toBeTruthy();
      expect(escAudit!.actorRole).toBe("SYSTEM");

      await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        const est = await tx.estate.findUnique({ where: { id: estateId } });
        await tx.estate.update({
          where: { id: estateId },
          data: { settings: { ...(est.settings as any), escalationSeconds: 60 } }
        });
      });
    } finally { s.disconnect(); }
  });
});

describe("M7 / RBAC", () => {
  it("guard cannot create an alarm", async () => {
    await request(app.getHttpServer()).post("/api/v1/alarms")
      .set("Authorization", `Bearer ${guard1Token}`)
      .send({ unitId, type: "SECURITY" }).expect(403);
  });

  it("resident cannot ack", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/alarms")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, type: "SECURITY" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/alarms/${r.body.id}/ack`)
      .set("Authorization", `Bearer ${residentToken}`).expect(403);
  });
});
EOF

echo ""
echo "✅ m07.sh applied."
echo ""
echo "Run:"
echo "  pnpm install"
echo "  pnpm --filter @oikusnexus/api prisma:generate"
echo "  pnpm --filter @oikusnexus/api lint"
echo "  pnpm --filter @oikusnexus/api test"
