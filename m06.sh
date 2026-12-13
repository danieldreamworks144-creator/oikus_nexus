#!/usr/bin/env bash
# =============================================================
# OikusNexus — m06.sh  (Milestone 6, corrected)
# Uploads + FCM + visitor log filters + CSV export + device registration
#
# CHANGED FROM PREVIOUS:
#   - Arrival/departure notifications are NO LONGER here. They live in
#     m05's visits.service inside the same transaction as the state change.
#     Notifying again here would double-fire every arrival.
#   - CSV export now includes entered_at to match the new visit model.
#
# Prereq: m05.sh applied (apps/api/src/visits/visits.service.ts exists)
# Run from oikusnexus/ root:  chmod +x m06.sh && ./m06.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/visits/visits.service.ts" ]; then
  echo "m05 must be applied first." >&2
  exit 1
fi

if [ -d "apps/api/src/uploads" ]; then
  echo "apps/api/src/uploads/ already exists — this milestone may already be applied." >&2
  exit 1
fi

echo "→ M6: uploads + FCM + visitor log + CSV"

# ── Dependencies ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/package.json";
const j = JSON.parse(fs.readFileSync(p, "utf8"));
j.dependencies = j.dependencies || {};
j.dependencies["@aws-sdk/client-s3"] = "^3.670.0";
j.dependencies["@aws-sdk/s3-request-presigner"] = "^3.670.0";
fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
JS

# ── Storage ──
mkdir -p apps/api/src/uploads/dto
mkdir -p apps/api/src/notifications/adapters

cat > apps/api/src/uploads/storage.service.ts <<'EOF'
import { Injectable, Logger } from "@nestjs/common";
import { S3Client, PutObjectCommand, GetObjectCommand } from "@aws-sdk/client-s3";
import { getSignedUrl } from "@aws-sdk/s3-request-presigner";
import { randomBytes } from "crypto";
export type UploadPurpose = "visitor_photo" | "incident_media" | "user_avatar";

@Injectable()
export class StorageService {
  private readonly log = new Logger(StorageService.name);
  private readonly client: S3Client | null;
  private readonly bucket: string;
  private readonly publicBase: string | null;

  constructor() {
    const { S3_ENDPOINT, S3_ACCESS_KEY, S3_SECRET_KEY, S3_REGION, S3_BUCKET } = process.env;
    this.bucket = S3_BUCKET || "oikusnexus-dev";
    this.publicBase = process.env.S3_PUBLIC_BASE_URL || null;
    if (!S3_ENDPOINT || !S3_ACCESS_KEY || !S3_SECRET_KEY) {
      this.log.warn("S3 not configured — returning mock URLs (dev only)");
      this.client = null; return;
    }
    this.client = new S3Client({
      endpoint: S3_ENDPOINT, region: S3_REGION || "us-east-1",
      credentials: { accessKeyId: S3_ACCESS_KEY, secretAccessKey: S3_SECRET_KEY },
      forcePathStyle: true
    });
  }

  async presignPut(estateId: string, purpose: UploadPurpose, contentType: string, sizeBytes: number) {
    const ext = contentType.split("/")[1]?.split(";")[0] || "bin";
    const id = randomBytes(12).toString("hex");
    const key = `estates/${estateId}/${purpose}/${Date.now()}-${id}.${ext}`;
    if (!this.client) {
      return { uploadUrl: `mock://upload/${key}`, key, publicUrl: `mock://public/${key}`,
               method: "PUT", headers: { "Content-Type": contentType }, expiresIn: 300, mocked: true };
    }
    const cmd = new PutObjectCommand({ Bucket: this.bucket, Key: key, ContentType: contentType, ContentLength: sizeBytes });
    const uploadUrl = await getSignedUrl(this.client, cmd, { expiresIn: 300 });
    let publicUrl: string;
    if (this.publicBase) publicUrl = `${this.publicBase.replace(/\/$/, "")}/${key}`;
    else {
      const getCmd = new GetObjectCommand({ Bucket: this.bucket, Key: key });
      publicUrl = await getSignedUrl(this.client, getCmd, { expiresIn: 60 * 60 * 24 * 7 });
    }
    return { uploadUrl, key, publicUrl, method: "PUT", headers: { "Content-Type": contentType }, expiresIn: 300, mocked: false };
  }
}
EOF

cat > apps/api/src/uploads/dto/presign.dto.ts <<'EOF'
import { IsIn, IsInt, IsString, Max, Min } from "class-validator";
const PURPOSES = ["visitor_photo", "incident_media", "user_avatar"];
const CTYPES = ["image/jpeg", "image/png", "image/webp", "image/heic", "video/mp4", "video/quicktime"];
export class PresignDto {
  @IsIn(PURPOSES) purpose!: string;
  @IsString() @IsIn(CTYPES) contentType!: string;
  @IsInt() @Min(1) @Max(25 * 1024 * 1024) sizeBytes!: number;
}
EOF

cat > apps/api/src/uploads/uploads.controller.ts <<'EOF'
import { Body, Controller, Post } from "@nestjs/common";
import { StorageService, type UploadPurpose } from "./storage.service";
import { PresignDto } from "./dto/presign.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";
@Controller("uploads")
export class UploadsController {
  constructor(private storage: StorageService) {}
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN")
  @Post("presign")
  presign(@CurrentUser() user: AuthUser, @Body() dto: PresignDto) {
    return this.storage.presignPut(requireEstate(user), dto.purpose as UploadPurpose, dto.contentType, dto.sizeBytes);
  }
}
EOF

cat > apps/api/src/uploads/uploads.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { UploadsController } from "./uploads.controller";
import { StorageService } from "./storage.service";
@Module({ controllers: [UploadsController], providers: [StorageService], exports: [StorageService] })
export class UploadsModule {}
EOF

# ── Expo Push adapter for the tokens registered by the mobile apps ──
cat > apps/api/src/notifications/adapters/expo.adapter.ts <<'EOF'
import type { NotificationAdapter, NotificationPayload } from "../types";

export class ExpoPushAdapter implements NotificationAdapter {
  get enabled(): boolean { return process.env.EXPO_PUSH_ENABLED === "true"; }

  async send(token: string, payload: NotificationPayload): Promise<void> {
    if (!/^(ExpoPushToken|ExponentPushToken)\[[A-Za-z0-9_-]+\]$/.test(token)) {
      throw new Error("unsupported_push_token");
    }
    const accessToken = process.env.EXPO_PUSH_ACCESS_TOKEN;
    const alarm = payload.data?.type === "alarm" || payload.data?.type === "alarm_escalated";
    const response = await fetch("https://exp.host/--/api/v2/push/send", {
      method: "POST",
      signal: AbortSignal.timeout(5000),
      headers: {
        "Content-Type": "application/json",
        ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {})
      },
      body: JSON.stringify({
        to: token,
        title: payload.title,
        body: payload.body,
        data: payload.data ?? {},
        ...(alarm ? { channelId: "alarms", priority: "high", sound: "default" } : {})
      })
    });
    if (!response.ok) throw new Error(`expo_http_${response.status}`);
    const result = await response.json() as { data?: { status?: string } };
    if (result.data?.status !== "ok") throw new Error("expo_ticket_rejected");
  }
}
EOF

cat > apps/api/src/notifications/adapters/expo.adapter.spec.ts <<'EOF'
import { afterEach, describe, expect, it, vi } from "vitest";
import { ExpoPushAdapter } from "./expo.adapter";

describe("ExpoPushAdapter", () => {
  const token = "ExponentPushToken[test-device]";
  const payload = { title: "Alarm", body: "Respond now", data: { type: "alarm" } };
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
  });

  it("sends Expo tokens using the Android alarm channel", async () => {
    vi.stubEnv("EXPO_PUSH_ACCESS_TOKEN", "test-access-token");
    const send = vi.fn(async (_url: string, _options: RequestInit) =>
      Response.json({ data: { status: "ok", id: "test-ticket" } })
    );
    vi.stubGlobal("fetch", send);
    await new ExpoPushAdapter().send(token, payload);
    const [url, options] = send.mock.calls[0];
    expect(url).toBe("https://exp.host/--/api/v2/push/send");
    expect(options.headers).toMatchObject({ Authorization: "Bearer test-access-token" });
    expect(JSON.parse(options.body as string)).toMatchObject({
      to: token, data: payload.data, channelId: "alarms", priority: "high"
    });
  });

  it("rejects a failed ticket even when Expo returns HTTP 200", async () => {
    vi.stubGlobal("fetch", vi.fn(async () =>
      Response.json({ data: { status: "error", details: { error: "DeviceNotRegistered" } } })
    ));
    await expect(new ExpoPushAdapter().send(token, payload)).rejects.toThrow("expo_ticket_rejected");
  });
});
EOF

# This replaces the console-only service installed by m05.
cat > apps/api/src/notifications/notifications.service.ts <<'EOF'
import { Injectable, Logger } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { ConsoleNotificationAdapter } from "./adapters/console.adapter";
import { ExpoPushAdapter } from "./adapters/expo.adapter";
import type { NotificationPayload } from "./types";

@Injectable()
export class NotificationsService {
  private readonly log = new Logger(NotificationsService.name);
  private readonly console = new ConsoleNotificationAdapter();
  private readonly expo = new ExpoPushAdapter();

  async notifyUser(estateId: string, userId: string, payload: NotificationPayload): Promise<void> {
    try {
      if (!this.expo.enabled) {
        if (process.env.NODE_ENV !== "production") await this.console.send(userId, payload);
        return;
      }
      const devices = await withTenant(estateId, (tx) => tx.device.findMany({
        where: { estateId, userId },
        select: { pushToken: true }
      }));
      for (const d of devices) {
        try { await this.expo.send(d.pushToken, payload); }
        catch (e) { this.log.warn(`Expo push failed: ${(e as Error).message}`); }
      }
    } catch {
      this.log.error("Could not load notification devices");
    }
  }

  async notifyMany(estateId: string, userIds: string[], payload: NotificationPayload): Promise<void> {
    await Promise.all(userIds.map((id) => this.notifyUser(estateId, id, payload)));
  }
}
EOF

cat > apps/api/src/notifications/notifications.module.ts <<'EOF'
import { Global, Module } from "@nestjs/common";
import { NotificationsService } from "./notifications.service";
@Global()
@Module({ providers: [NotificationsService], exports: [NotificationsService] })
export class NotificationsModule {}
EOF

# ── Device registration ──
cat > apps/api/src/me/dto/device.dto.ts <<'EOF'
import { IsIn, IsOptional, IsString, Length } from "class-validator";
export class RegisterDeviceDto {
  @IsString() @Length(20, 500) pushToken!: string;
  @IsString() @IsIn(["android", "ios"]) platform!: string;
  @IsOptional() @IsString() appVersion?: string;
}
EOF

node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/me/me.service.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("listDevices")) {
  src = src.replace(
    "  async removeContact(",
`  async registerDevice(estateId: string, userId: string, dto: { pushToken: string; platform: string; appVersion?: string }) {
    return withTenant(estateId, async (tx) => {
      const existing = await tx.device.findFirst({ where: { estateId, userId, pushToken: dto.pushToken } });
      if (existing) return tx.device.update({
        where: { id: existing.id },
        data: { platform: dto.platform, appVersion: dto.appVersion, lastSeenAt: new Date() }
      });
      return tx.device.create({ data: { estateId, userId, pushToken: dto.pushToken, platform: dto.platform, appVersion: dto.appVersion } });
    });
  }
  async listDevices(estateId: string, userId: string) {
    return withTenant(estateId, async (tx) => tx.device.findMany({
      where: { estateId, userId }, orderBy: { lastSeenAt: "desc" },
      select: { id: true, platform: true, appVersion: true, lastSeenAt: true }
    }));
  }
  async removeDevice(estateId: string, userId: string, id: string) {
    return withTenant(estateId, async (tx) => {
      const d = await tx.device.findFirst({ where: { id, userId, estateId } });
      if (!d) throw new NotFoundException();
      await tx.device.delete({ where: { id } });
      return { ok: true };
    });
  }
  async removeContact(`
  );
  fs.writeFileSync(p, src);
}
JS

node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/me/me.controller.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("devices")) {
  src = src.replace(
    'import { UpdateMeDto, CreateContactDto } from "./dto/me.dto";',
    'import { UpdateMeDto, CreateContactDto } from "./dto/me.dto";\nimport { RegisterDeviceDto } from "./dto/device.dto";'
  );
  src = src.replace(
    '  @Delete("contacts/:id")\n  removeContact(',
`  @Post("devices")
  registerDevice(@CurrentUser() user: AuthUser, @Body() dto: RegisterDeviceDto) {
    return this.me.registerDevice(requireEstate(user), user.userId, dto);
  }
  @Get("devices")
  listDevices(@CurrentUser() user: AuthUser) { return this.me.listDevices(requireEstate(user), user.userId); }
  @Delete("devices/:id")
  removeDevice(@CurrentUser() user: AuthUser, @Param("id") id: string) {
    return this.me.removeDevice(requireEstate(user), user.userId, id);
  }
  @Delete("contacts/:id")
  removeContact(`
  );
  fs.writeFileSync(p, src);
}
JS

# ── Visitor log filters + CSV ──
cat > apps/api/src/visits/visits.export.ts <<'EOF'
export interface VisitFilters {
  from?: string; to?: string; unitId?: string; visitor?: string;
  guardId?: string; status?: string; page?: number; pageSize?: number;
}
export function csvEscape(v: unknown): string {
  if (v === null || v === undefined) return "";
  const s = String(v);
  if (/[",\n\r]/.test(s)) return '"' + s.replace(/"/g, '""') + '"';
  return s;
}
export function csvLine(cols: unknown[]): string { return cols.map(csvEscape).join(",") + "\r\n"; }
export const CSV_HEADERS = [
  "visit_id", "check_in_at", "entered_at", "check_out_at",
  "unit", "visitor_name", "visitor_phone", "purpose",
  "vehicle_plate", "guard_name", "approval_status", "pass_id"
];
EOF

cat > apps/api/src/visits/visits.list.ts <<'EOF'
import { Injectable } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { VisitFilters } from "./visits.export";

@Injectable()
export class VisitsListService {
  private buildWhere(estateId: string, filters: VisitFilters) {
    const where: any = { estateId };
    if (filters.from) where.checkInAt = { ...(where.checkInAt || {}), gte: new Date(filters.from) };
    if (filters.to) where.checkInAt = { ...(where.checkInAt || {}), lte: new Date(filters.to) };
    if (filters.unitId) where.unitId = filters.unitId;
    if (filters.guardId) where.loggedBy = filters.guardId;
    if (filters.status) where.approvalStatus = filters.status;
    if (filters.visitor) where.visitorName = { contains: filters.visitor, mode: "insensitive" };
    return where;
  }
  async list(estateId: string, filters: VisitFilters) {
    const page = Math.max(1, filters.page ?? 1);
    const pageSize = Math.min(200, Math.max(1, filters.pageSize ?? 50));
    const where = this.buildWhere(estateId, filters);
    return withTenant(estateId, async (tx) => {
      const [rows, total] = await Promise.all([
        tx.visitLog.findMany({
          where, include: { unit: { select: { id: true, displayName: true, block: true, label: true } } },
          orderBy: { checkInAt: "desc" }, skip: (page - 1) * pageSize, take: pageSize
        }),
        tx.visitLog.count({ where })
      ]);
      const guardIds = Array.from(new Set(rows.map((r) => r.loggedBy)));
      const guards = await tx.user.findMany({
        where: { id: { in: guardIds }, estateId }, select: { id: true, name: true }
      });
      const map = new Map(guards.map((g) => [g.id, g.name]));
      return {
        data: rows.map((r) => ({ ...r, guardName: map.get(r.loggedBy) ?? null })),
        page, pageSize, total, pages: Math.ceil(total / pageSize)
      };
    });
  }
  async *exportBatches(estateId: string, filters: VisitFilters, batchSize = 500) {
    const where = this.buildWhere(estateId, filters);
    let cursor: string | undefined, processed = 0;
    while (true) {
      const batch = await withTenant(estateId, (tx) =>
        tx.visitLog.findMany({
          where, include: { unit: { select: { displayName: true } } },
          orderBy: { checkInAt: "asc" }, take: batchSize,
          ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {})
        })
      );
      if (batch.length === 0) break;
      const guards = await withTenant(estateId, (tx) =>
        tx.user.findMany({
          where: { id: { in: Array.from(new Set(batch.map((r) => r.loggedBy))) }, estateId },
          select: { id: true, name: true }
        })
      );
      const map = new Map(guards.map((g) => [g.id, g.name]));
      yield batch.map((r) => ({ ...r, guardName: map.get(r.loggedBy) ?? "" }));
      processed += batch.length;
      if (batch.length < batchSize) break;
      if (processed > 50000) throw new Error("Export >50,000 rows — narrow the range");
      cursor = batch[batch.length - 1].id;
    }
  }
}
EOF

# Extend visits controller (append export + list endpoints)
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/visits/visits.controller.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("export.csv")) {
  src = src.replace(
    'import { CheckinDto } from "./dto/checkin.dto";',
`import { CheckinDto } from "./dto/checkin.dto";
import { VisitsListService } from "./visits.list";
import { CSV_HEADERS, csvLine, type VisitFilters } from "./visits.export";
import { Res, Query } from "@nestjs/common";
import type { Response } from "express";`
  );
  src = src.replace(
    "export class VisitsController {\n  constructor(private visits: VisitsService) {}",
    "export class VisitsController {\n  constructor(private visits: VisitsService, private listSvc: VisitsListService) {}"
  );
  src = src.replace(
    '  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get("inside-now")',
`  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get("export.csv")
  async exportCsv(@CurrentUser() user: AuthUser, @Res() res: Response, @Query() filters: VisitFilters) {
    const estateId = requireEstate(user);
    const today = new Date().toISOString().slice(0, 10);
    res.setHeader("Content-Type", "text/csv; charset=utf-8");
    res.setHeader("Content-Disposition", 'attachment; filename="visits-' + today + '.csv"');
    res.write(csvLine(CSV_HEADERS));
    try {
      for await (const batch of this.listSvc.exportBatches(estateId, filters)) {
        for (const r of batch) {
          res.write(csvLine([r.id, r.checkInAt.toISOString(),
            r.enteredAt ? r.enteredAt.toISOString() : "",
            r.checkOutAt ? r.checkOutAt.toISOString() : "",
            r.unit?.displayName ?? "", r.visitorName, r.phone ?? "", r.purpose ?? "",
            r.vehiclePlate ?? "", r.guardName, r.approvalStatus, r.passId ?? ""]));
        }
      }
    } catch (e) { res.write(csvLine(["ERROR: " + (e as Error).message])); }
    res.end();
  }

  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get()
  list(@CurrentUser() u: AuthUser, @Query() filters: VisitFilters) {
    return this.listSvc.list(requireEstate(u), filters);
  }

  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get("inside-now")`
  );
  fs.writeFileSync(p, src);
}
JS

cat > apps/api/src/visits/visits.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { JwtModule } from "@nestjs/jwt";
import { VisitsController } from "./visits.controller";
import { VisitsService } from "./visits.service";
import { VisitsListService } from "./visits.list";
import { VisitsGateway } from "./visits.gateway";
import { ApprovalSweeper } from "./approval-sweeper.service";
import { PassesModule } from "../passes/passes.module";
import { UploadsModule } from "../uploads/uploads.module";
import { PrismaService } from "../common/prisma/prisma.service";
@Module({
  imports: [JwtModule.register({}), PassesModule, UploadsModule],
  controllers: [VisitsController],
  providers: [VisitsService, VisitsListService, VisitsGateway, ApprovalSweeper, PrismaService],
  exports: [VisitsGateway, ApprovalSweeper, UploadsModule]
})
export class VisitsModule {}
EOF

# ── Register UploadsModule in AppModule ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("UploadsModule")) {
  src = src.replace(
    'import { VisitsModule } from "./visits/visits.module";',
    'import { VisitsModule } from "./visits/visits.module";\nimport { UploadsModule } from "./uploads/uploads.module";'
  );
  src = src.replace("PassesModule, VisitsModule]", "PassesModule, VisitsModule, UploadsModule]");
  fs.writeFileSync(p, src);
}
JS

# ── Env ──
if ! grep -q "S3_PUBLIC_BASE_URL" .env.example; then
  echo "" >> .env.example
  echo "S3_PUBLIC_BASE_URL=" >> .env.example
fi

# ── Tests ──
cat > apps/api/test/m06.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import type { AddressInfo } from "net";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";

let app: INestApplication, prisma: PrismaService, jwt: JwtService;
let baseUrl: string;
let estateId: string, unitId: string;
let guardId: string, residentId: string;
let guardToken: string, residentToken: string;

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
  baseUrl = `http://localhost:${(app.getHttpServer().address() as AddressInfo).port}/api/v1`;
  prisma = app.get(PrismaService);
  jwt = app.get(JwtService, { strict: false });

  const now = Date.now();
  const c = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    const e = await tx.estate.create({ data: { name: "M6", slug: `m6-${now}` } });
    const u = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const g = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349444000002", name: "Guard Musa", role: "GUARD", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349444000003", name: "Res", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r.id, unitId: u.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { e: e.id, u: u.id, g: g.id, r: r.id };
  });
  estateId = c.e; unitId = c.u;
  guardId = c.g; residentId = c.r;
  guardToken = sign(guardId, estateId, "GUARD");
  residentToken = sign(residentId, estateId, "RESIDENT");
});

afterAll(async () => {
  // The disposable database keeps fixture audit records intact.
  await app?.close();
});

async function makePass(name = "Guest") {
  const r = await request(app.getHttpServer()).post("/api/v1/passes")
    .set("Authorization", `Bearer ${residentToken}`)
    .send({ unitId, guestName: name,
            validFrom: new Date(Date.now() - 60000).toISOString(),
            validTo: new Date(Date.now() + 3600000).toISOString() }).expect(201);
  return r.body;
}

describe("M6 / Upload presign", () => {
  it("returns presigned PUT", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/uploads/presign")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ purpose: "visitor_photo", contentType: "image/jpeg", sizeBytes: 512000 }).expect(201);
    expect(r.body.key).toMatch(/^estates\/.+\/visitor_photo\//);
  });
});

describe("M6 / Devices", () => {
  it("registers + lists", async () => {
    const token = "ExpoPushToken[test-device-" + Math.random().toString(36).slice(2) + "]";
    const d = await request(app.getHttpServer()).post("/api/v1/me/devices")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ pushToken: token, platform: "android", appVersion: "1.0.0" }).expect(201);
    const list = await request(app.getHttpServer()).get("/api/v1/me/devices")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    expect(list.body.some((x: any) => x.id === d.body.id)).toBe(true);
  });
});

describe("M6 / Visitor log + CSV", () => {
  beforeAll(async () => {
    for (const name of ["Ada Obi", "Chike Obi", "Funmi Bello", "Kwame Mensah"]) {
      const p = await makePass(name);
      await request(app.getHttpServer()).post("/api/v1/visits/checkin")
        .set("Authorization", `Bearer ${guardToken}`)
        .send({ passId: p.id }).expect(201);
    }
  });
  it("paginates", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/visits?page=1&pageSize=2")
      .set("Authorization", `Bearer ${guardToken}`).expect(200);
    expect(r.body.data.length).toBe(2);
  });
  it("filters by visitor", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/visits?visitor=obi")
      .set("Authorization", `Bearer ${guardToken}`).expect(200);
    expect(r.body.data.every((x: any) => /obi/i.test(x.visitorName))).toBe(true);
  });
  it("CSV includes entered_at", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/visits/export.csv")
      .set("Authorization", `Bearer ${guardToken}`)
      .buffer(true).parse((rs, cb) => { let d = ""; rs.on("data", (c) => d += c); rs.on("end", () => cb(null, d)); })
      .expect(200);
    const lines = (r.body as unknown as string).split(/\r?\n/).filter(Boolean);
    expect(lines[0]).toContain("entered_at");
    expect(lines[0]).toContain("guard_name");
  });
});
EOF

echo ""
echo "✅ m06.sh applied."
