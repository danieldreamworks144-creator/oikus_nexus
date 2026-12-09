#!/usr/bin/env bash
# =============================================================
# OikusNexus — m03.sh  (Milestone 3)
# Estates, Units, Residents, Households, /me
# Run from the oikusnexus/ root:  chmod +x m03.sh && ./m03.sh
# =============================================================
set -euo pipefail

if [ ! -d "apps/api/src/auth" ]; then
  echo "Run this from the oikusnexus/ root." >&2; exit 1
fi

echo "→ M3: estates, units, residents, households, me"

# ── 1. packages/shared ──
mkdir -p packages/shared/src/schemas
cat > packages/shared/package.json <<'EOF'
{
  "name": "@oikusnexus/shared",
  "version": "0.1.0",
  "private": true,
  "main": "dist/index.js",
  "types": "dist/index.d.ts",
  "scripts": { "build": "tsc" },
  "devDependencies": { "typescript": "^5.6.2" }
}
EOF

cat > packages/shared/tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022", "module": "commonjs", "declaration": true,
    "outDir": "dist", "rootDir": "src", "strict": true,
    "esModuleInterop": true, "skipLibCheck": true
  },
  "include": ["src/**/*"]
}
EOF

cat > packages/shared/src/constants.ts <<'EOF'
export const ROLES = {
  RESIDENT: "RESIDENT", HOUSEHOLD_MEMBER: "HOUSEHOLD_MEMBER",
  GUARD: "GUARD", SUPERVISOR: "SUPERVISOR",
  ESTATE_ADMIN: "ESTATE_ADMIN", SUPER_ADMIN: "SUPER_ADMIN"
} as const;
export type Role = typeof ROLES[keyof typeof ROLES];
export const USER_STATUS = { INVITED: "INVITED", ACTIVE: "ACTIVE", SUSPENDED: "SUSPENDED" } as const;
export const DEFAULT_HOUSEHOLD_PERMISSIONS = {
  createPass: true, approveWalkin: false, manageMembers: false, raiseAlarm: true
} as const;
export const OWNER_PERMISSIONS = {
  createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true
} as const;
EOF

cat > packages/shared/src/rbac.ts <<'EOF'
export const READ_ROLES = ["RESIDENT", "HOUSEHOLD_MEMBER", "GUARD", "SUPERVISOR", "ESTATE_ADMIN"] as const;
export const ADMIN_WRITE_ROLES = ["ESTATE_ADMIN"] as const;
export const GUARD_WRITE_ROLES = ["GUARD", "SUPERVISOR"] as const;
EOF

cat > packages/shared/src/index.ts <<'EOF'
export * from "./constants";
export * from "./rbac";
EOF

# ── 2. api deps + types fix ──
node -e '
const fs = require("fs");
const p = "apps/api/package.json";
const j = JSON.parse(fs.readFileSync(p, "utf8"));
j.dependencies = j.dependencies || {};
j.dependencies["csv-parse"] = "^5.5.6";
j.devDependencies = j.devDependencies || {};
j.devDependencies["jsonwebtoken"] = "^9.0.2";
j.devDependencies["@types/jsonwebtoken"] = "^9.0.7";
fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
'

cat > apps/api/src/auth/types.ts <<'EOF'
import { ForbiddenException } from "@nestjs/common";
export interface AuthUser { userId: string; estateId: string | null; role: string; }
export function requireEstate(user: AuthUser): string {
  if (!user.estateId) throw new ForbiddenException("Estate context required");
  return user.estateId;
}
EOF

cat > apps/api/src/main.ts <<'EOF'
import { NestFactory } from "@nestjs/core";
import { ValidationPipe } from "@nestjs/common";
import * as express from "express";
import { AppModule } from "./app.module";
async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  app.setGlobalPrefix("api/v1");
  app.use(express.text({ type: ["text/csv", "text/plain"], limit: "4mb" }));
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.listen(process.env.PORT ?? 4000);
}
bootstrap();
EOF

# ── 3. Estates module ──
mkdir -p apps/api/src/estates/dto

cat > apps/api/src/estates/dto/create-estate.dto.ts <<'EOF'
import { IsString, IsOptional, Matches, Length } from "class-validator";
export class CreateEstateDto {
  @IsString() @Length(2, 120) name!: string;
  @IsString() @Matches(/^[a-z0-9][a-z0-9-]{2,60}$/) slug!: string;
  @IsString() @Matches(/^\+[1-9]\d{7,14}$/) adminPhone!: string;
  @IsString() @Length(2, 120) adminName!: string;
  @IsOptional() @IsString() adminEmail?: string;
  @IsOptional() @IsString() country?: string;
}
EOF

cat > apps/api/src/estates/dto/update-estate.dto.ts <<'EOF'
import { IsOptional, IsString, IsObject } from "class-validator";
export class UpdateEstateDto {
  @IsOptional() @IsString() name?: string;
  @IsOptional() @IsString() logoUrl?: string;
  @IsOptional() @IsString() country?: string;
  @IsOptional() @IsString() timezone?: string;
  @IsOptional() @IsString() currency?: string;
  @IsOptional() @IsObject() settings?: Record<string, unknown>;
}
EOF

cat > apps/api/src/estates/estates.service.ts <<'EOF'
import { ConflictException, Injectable, NotFoundException } from "@nestjs/common";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
import { withTenant } from "../prisma/tenant";
import { CreateEstateDto } from "./dto/create-estate.dto";
import { UpdateEstateDto } from "./dto/update-estate.dto";

@Injectable()
export class EstatesService {
  constructor(private prisma: PrismaService, private audit: AuditService) {}

  async create(dto: CreateEstateDto, ip: string) {
    const created = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      const existing = await tx.estate.findUnique({ where: { slug: dto.slug } });
      if (existing) throw new ConflictException("Slug already in use");
      const estate = await tx.estate.create({
        data: { name: dto.name, slug: dto.slug, country: dto.country ?? "NG",
                settings: { approvalTimeoutSeconds: 120, walkinPolicy: "guard_discretion",
                            photoRetentionDays: 90,
                            features: { patrol: false, payments: false, cctv: false } } }
      });
      const admin = await tx.user.create({
        data: { estateId: estate.id, phoneE164: dto.adminPhone, email: dto.adminEmail,
                name: dto.adminName, role: "ESTATE_ADMIN", status: "ACTIVE" }
      });
      return { estateId: estate.id, adminId: admin.id, slug: estate.slug };
    });
    await this.audit.log({
      estateId: created.estateId, actorId: created.adminId, actorRole: "ESTATE_ADMIN",
      action: "ESTATE_CREATED", entityType: "Estate", entityId: created.estateId, ip
    });
    return created;
  }

  async getMe(estateId: string) {
    return withTenant(estateId, async (tx) => {
      const e = await tx.estate.findUnique({ where: { id: estateId } });
      if (!e) throw new NotFoundException();
      return e;
    });
  }

  async updateMe(estateId: string, actorId: string, dto: UpdateEstateDto, ip: string) {
    const { before, after } = await withTenant(estateId, async (tx) => {
      const b = await tx.estate.findUnique({ where: { id: estateId } });
      if (!b) throw new NotFoundException();
      const a = await tx.estate.update({
        where: { id: estateId },
        data: { name: dto.name ?? undefined, logoUrl: dto.logoUrl ?? undefined,
                country: dto.country ?? undefined, timezone: dto.timezone ?? undefined,
                currency: dto.currency ?? undefined,
                settings: dto.settings ? { ...(b.settings as any), ...dto.settings } : undefined }
      });
      return { before: b, after: a };
    });
    await this.audit.log({
      estateId, actorId, actorRole: "ESTATE_ADMIN",
      action: "ESTATE_UPDATED", entityType: "Estate", entityId: estateId,
      before: { name: before.name, settings: before.settings },
      after: { name: after.name, settings: after.settings }, ip
    });
    return after;
  }
}
EOF

cat > apps/api/src/estates/estates.controller.ts <<'EOF'
import { Body, Controller, Get, HttpCode, Patch, Post, Req } from "@nestjs/common";
import type { Request } from "express";
import { EstatesService } from "./estates.service";
import { CreateEstateDto } from "./dto/create-estate.dto";
import { UpdateEstateDto } from "./dto/update-estate.dto";
import { Public } from "../auth/decorators/public.decorator";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";
@Controller("estates")
export class EstatesController {
  constructor(private estates: EstatesService) {}
  @Public() @Post() @HttpCode(201)
  create(@Body() dto: CreateEstateDto, @Req() req: Request) { return this.estates.create(dto, req.ip ?? ""); }
  @Get("me")
  getMe(@CurrentUser() user: AuthUser) { return this.estates.getMe(requireEstate(user)); }
  @Roles("ESTATE_ADMIN") @Patch("me")
  updateMe(@CurrentUser() user: AuthUser, @Body() dto: UpdateEstateDto, @Req() req: Request) {
    return this.estates.updateMe(requireEstate(user), user.userId, dto, req.ip ?? "");
  }
}
EOF

cat > apps/api/src/estates/estates.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { EstatesController } from "./estates.controller";
import { EstatesService } from "./estates.service";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
@Module({
  controllers: [EstatesController],
  providers: [EstatesService, PrismaService, AuditService]
})
export class EstatesModule {}
EOF

# ── 4. Units module ──
mkdir -p apps/api/src/units/dto

cat > apps/api/src/units/dto/unit.dto.ts <<'EOF'
import { IsOptional, IsString, Length } from "class-validator";
export class CreateUnitDto {
  @IsOptional() @IsString() @Length(1, 40) block?: string;
  @IsString() @Length(1, 40) label!: string;
  @IsString() @Length(1, 120) displayName!: string;
}
export class UpdateUnitDto {
  @IsOptional() @IsString() @Length(1, 40) block?: string;
  @IsOptional() @IsString() @Length(1, 40) label?: string;
  @IsOptional() @IsString() @Length(1, 120) displayName?: string;
}
EOF

cat > apps/api/src/units/units.service.ts <<'EOF'
import { BadRequestException, ConflictException, Injectable, NotFoundException } from "@nestjs/common";
import { parse } from "csv-parse/sync";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { CreateUnitDto, UpdateUnitDto } from "./dto/unit.dto";
@Injectable()
export class UnitsService {
  constructor(private audit: AuditService) {}
  async list(estateId: string, search?: string) {
    return withTenant(estateId, async (tx) => {
      const where: any = { estateId, deletedAt: null };
      if (search) where.OR = [
        { displayName: { contains: search, mode: "insensitive" } },
        { label: { contains: search, mode: "insensitive" } },
        { block: { contains: search, mode: "insensitive" } }
      ];
      return tx.unit.findMany({ where, orderBy: [{ block: "asc" }, { label: "asc" }] });
    });
  }
  async create(estateId: string, actorId: string, dto: CreateUnitDto, ip: string) {
    const created = await withTenant(estateId, async (tx) => {
      const dupe = await tx.unit.findFirst({ where: { estateId, block: dto.block ?? null, label: dto.label, deletedAt: null } });
      if (dupe) throw new ConflictException("Unit already exists");
      return tx.unit.create({ data: { estateId, block: dto.block ?? null, label: dto.label, displayName: dto.displayName } });
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "UNIT_CREATED", entityType: "Unit", entityId: created.id,
                           after: { displayName: created.displayName }, ip });
    return created;
  }
  async update(estateId: string, actorId: string, id: string, dto: UpdateUnitDto, ip: string) {
    const result = await withTenant(estateId, async (tx) => {
      const before = await tx.unit.findFirst({ where: { id, estateId, deletedAt: null } });
      if (!before) throw new NotFoundException("Unit not found");
      const after = await tx.unit.update({
        where: { id },
        data: { block: dto.block ?? undefined, label: dto.label ?? undefined, displayName: dto.displayName ?? undefined }
      });
      return { before, after };
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "UNIT_UPDATED", entityType: "Unit", entityId: id,
                           before: { displayName: result.before.displayName },
                           after: { displayName: result.after.displayName }, ip });
    return result.after;
  }
  async softDelete(estateId: string, actorId: string, id: string, ip: string) {
    const u = await withTenant(estateId, async (tx) => {
      const found = await tx.unit.findFirst({ where: { id, estateId, deletedAt: null } });
      if (!found) throw new NotFoundException("Unit not found");
      return tx.unit.update({ where: { id }, data: { deletedAt: new Date() } });
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "UNIT_DELETED", entityType: "Unit", entityId: id, ip });
    return { ok: true, id: u.id };
  }
  async importCsv(estateId: string, actorId: string, csv: string, ip: string) {
    if (!csv || typeof csv !== "string") throw new BadRequestException("Body must be CSV");
    let rows: any[];
    try { rows = parse(csv, { columns: true, skip_empty_lines: true, trim: true }); }
    catch (e) { throw new BadRequestException(`Invalid CSV: ${(e as Error).message}`); }
    if (rows.length === 0) throw new BadRequestException("No data rows");
    if (rows.length > 5000) throw new BadRequestException("Too many rows");
    const result = await withTenant(estateId, async (tx) => {
      let created = 0, skipped = 0;
      const errors: Array<{ row: number; reason: string }> = [];
      for (let i = 0; i < rows.length; i++) {
        const row = rows[i];
        if (!row.label || !row.displayName) { errors.push({ row: i + 2, reason: "required" }); skipped++; continue; }
        const dupe = await tx.unit.findFirst({ where: { estateId, block: row.block || null, label: row.label, deletedAt: null } });
        if (dupe) { skipped++; continue; }
        await tx.unit.create({ data: { estateId, block: row.block || null, label: row.label, displayName: row.displayName } });
        created++;
      }
      return { created, skipped, errors };
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "UNITS_IMPORTED", entityType: "Unit",
                           after: { created: result.created, skipped: result.skipped }, ip });
    return result;
  }
}
EOF

cat > apps/api/src/units/units.controller.ts <<'EOF'
import { Body, Controller, Delete, Get, Param, Patch, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { UnitsService } from "./units.service";
import { CreateUnitDto, UpdateUnitDto } from "./dto/unit.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";
@Controller("units")
export class UnitsController {
  constructor(private units: UnitsService) {}
  @Get()
  list(@CurrentUser() user: AuthUser, @Query("q") q?: string) { return this.units.list(requireEstate(user), q); }
  @Roles("ESTATE_ADMIN") @Post()
  create(@CurrentUser() user: AuthUser, @Body() dto: CreateUnitDto, @Req() req: Request) {
    return this.units.create(requireEstate(user), user.userId, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Patch(":id")
  update(@CurrentUser() user: AuthUser, @Param("id") id: string, @Body() dto: UpdateUnitDto, @Req() req: Request) {
    return this.units.update(requireEstate(user), user.userId, id, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Delete(":id")
  remove(@CurrentUser() user: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.units.softDelete(requireEstate(user), user.userId, id, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Post("import")
  importCsv(@CurrentUser() user: AuthUser, @Req() req: Request) {
    return this.units.importCsv(requireEstate(user), user.userId, req.body as string, req.ip ?? "");
  }
}
EOF

cat > apps/api/src/units/units.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { UnitsController } from "./units.controller";
import { UnitsService } from "./units.service";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
@Module({ controllers: [UnitsController], providers: [UnitsService, PrismaService, AuditService] })
export class UnitsModule {}
EOF

# ── 5. Users module ──
mkdir -p apps/api/src/users/dto

cat > apps/api/src/users/dto/user.dto.ts <<'EOF'
import { IsEmail, IsIn, IsOptional, IsString, Length, Matches } from "class-validator";
const ROLES = ["RESIDENT","HOUSEHOLD_MEMBER","GUARD","SUPERVISOR","ESTATE_ADMIN"];
export class CreateUserDto {
  @IsString() @Matches(/^\+[1-9]\d{7,14}$/) phoneE164!: string;
  @IsString() @Length(1, 120) name!: string;
  @IsOptional() @IsEmail() email?: string;
  @IsIn(ROLES) role!: string;
}
export class UpdateUserDto {
  @IsOptional() @IsString() @Length(1, 120) name?: string;
  @IsOptional() @IsEmail() email?: string;
  @IsOptional() @IsIn(ROLES) role?: string;
  @IsOptional() @IsIn(["INVITED","ACTIVE","SUSPENDED"]) status?: string;
}
export class InviteUserDto {
  @IsString() @Matches(/^\+[1-9]\d{7,14}$/) phoneE164!: string;
  @IsString() @Length(1, 120) name!: string;
  @IsIn(ROLES) role!: string;
}
EOF

cat > apps/api/src/users/users.service.ts <<'EOF'
import { BadRequestException, ConflictException, Injectable, NotFoundException } from "@nestjs/common";
import { parse } from "csv-parse/sync";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { SmsService } from "../auth/sms/sms.service";
import { CreateUserDto, UpdateUserDto, InviteUserDto } from "./dto/user.dto";
const OWNER = { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true };
const MEMBER = { createPass: true, approveWalkin: false, manageMembers: false, raiseAlarm: true };
@Injectable()
export class UsersService {
  constructor(private audit: AuditService, private sms: SmsService) {}
  async list(estateId: string, role?: string, q?: string) {
    return withTenant(estateId, async (tx) => {
      const where: any = { estateId, deletedAt: null };
      if (role) where.role = role;
      if (q) where.OR = [
        { name: { contains: q, mode: "insensitive" } },
        { phoneE164: { contains: q } },
        { email: { contains: q, mode: "insensitive" } }
      ];
      return tx.user.findMany({
        where, orderBy: { name: "asc" },
        select: { id: true, name: true, phoneE164: true, email: true, role: true, status: true, createdAt: true }
      });
    });
  }
  async create(estateId: string, actorId: string, dto: CreateUserDto, ip: string) {
    const created = await withTenant(estateId, async (tx) => {
      const dupe = await tx.user.findFirst({ where: { estateId, phoneE164: dto.phoneE164, deletedAt: null } });
      if (dupe) throw new ConflictException("Phone already in estate");
      return tx.user.create({
        data: { estateId, phoneE164: dto.phoneE164, name: dto.name, email: dto.email,
                role: dto.role as any, status: "ACTIVE" },
        select: { id: true, name: true, phoneE164: true, role: true, status: true }
      });
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "USER_CREATED", entityType: "User", entityId: created.id,
                           after: { phone: created.phoneE164, role: created.role }, ip });
    return created;
  }
  async update(estateId: string, actorId: string, id: string, dto: UpdateUserDto, ip: string) {
    const result = await withTenant(estateId, async (tx) => {
      const before = await tx.user.findFirst({ where: { id, estateId, deletedAt: null } });
      if (!before) throw new NotFoundException("User not found");
      const after = await tx.user.update({
        where: { id },
        data: { name: dto.name ?? undefined, email: dto.email ?? undefined,
                role: dto.role as any, status: dto.status as any },
        select: { id: true, name: true, phoneE164: true, role: true, status: true }
      });
      return { before, after };
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "USER_UPDATED", entityType: "User", entityId: id,
                           before: { role: result.before.role, status: result.before.status },
                           after: { role: result.after.role, status: result.after.status }, ip });
    return result.after;
  }
  async invite(estateId: string, actorId: string, dto: InviteUserDto, ip: string) {
    const user = await withTenant(estateId, async (tx) => {
      const existing = await tx.user.findFirst({ where: { estateId, phoneE164: dto.phoneE164, deletedAt: null } });
      if (existing) return existing;
      return tx.user.create({
        data: { estateId, phoneE164: dto.phoneE164, name: dto.name, role: dto.role as any, status: "INVITED" }
      });
    });
    await this.sms.send(dto.phoneE164, `You've been invited to OikusNexus.`);
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "USER_INVITED", entityType: "User", entityId: user.id,
                           after: { phone: dto.phoneE164, role: dto.role }, ip });
    return { ok: true, userId: user.id };
  }
  async importCsv(estateId: string, actorId: string, csv: string, ip: string) {
    if (!csv || typeof csv !== "string") throw new BadRequestException("Body must be CSV");
    let rows: any[];
    try { rows = parse(csv, { columns: true, skip_empty_lines: true, trim: true }); }
    catch (e) { throw new BadRequestException(`Invalid CSV: ${(e as Error).message}`); }
    if (rows.length === 0) throw new BadRequestException("No data rows");
    if (rows.length > 5000) throw new BadRequestException("Too many rows");
    const result = await withTenant(estateId, async (tx) => {
      let usersCreated = 0, householdsCreated = 0, unitsCreated = 0, skipped = 0;
      const errors: Array<{ row: number; reason: string }> = [];
      for (let i = 0; i < rows.length; i++) {
        const r = rows[i];
        if (!r.phone || !r.name || !r.label) { errors.push({ row: i + 2, reason: "required" }); skipped++; continue; }
        if (!/^\+[1-9]\d{7,14}$/.test(r.phone)) { errors.push({ row: i + 2, reason: "invalid phone" }); skipped++; continue; }
        const role = (r.role || "RESIDENT").toUpperCase();
        if (!["RESIDENT","HOUSEHOLD_MEMBER","GUARD","SUPERVISOR","ESTATE_ADMIN"].includes(role)) {
          errors.push({ row: i + 2, reason: `invalid role '${r.role}'` }); skipped++; continue;
        }
        let unit = await tx.unit.findFirst({ where: { estateId, block: r.block || null, label: r.label, deletedAt: null } });
        if (!unit) {
          unit = await tx.unit.create({
            data: { estateId, block: r.block || null, label: r.label, displayName: r.displayName || `Unit ${r.label}` }
          });
          unitsCreated++;
        }
        let user = await tx.user.findFirst({ where: { estateId, phoneE164: r.phone, deletedAt: null } });
        if (!user) {
          user = await tx.user.create({
            data: { estateId, phoneE164: r.phone, name: r.name, role: role as any, status: "ACTIVE" }
          });
          usersCreated++;
        }
        const m = await tx.householdMember.findUnique({ where: { userId_unitId: { userId: user.id, unitId: unit.id } } });
        if (!m) {
          await tx.householdMember.create({
            data: { estateId, userId: user.id, unitId: unit.id,
                    relationship: r.relationship || "owner",
                    permissions: role === "RESIDENT" ? OWNER : MEMBER }
          });
          householdsCreated++;
        }
      }
      return { usersCreated, householdsCreated, unitsCreated, skipped, errors };
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "USERS_IMPORTED", entityType: "User", after: result, ip });
    return result;
  }
}
EOF

cat > apps/api/src/users/users.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Patch, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { UsersService } from "./users.service";
import { CreateUserDto, UpdateUserDto, InviteUserDto } from "./dto/user.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";
@Controller("users")
export class UsersController {
  constructor(private users: UsersService) {}
  @Roles("ESTATE_ADMIN", "SUPERVISOR") @Get()
  list(@CurrentUser() user: AuthUser, @Query("role") role?: string, @Query("q") q?: string) {
    return this.users.list(requireEstate(user), role, q);
  }
  @Roles("ESTATE_ADMIN") @Post()
  create(@CurrentUser() user: AuthUser, @Body() dto: CreateUserDto, @Req() req: Request) {
    return this.users.create(requireEstate(user), user.userId, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Patch(":id")
  update(@CurrentUser() user: AuthUser, @Param("id") id: string, @Body() dto: UpdateUserDto, @Req() req: Request) {
    return this.users.update(requireEstate(user), user.userId, id, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Post("invite")
  invite(@CurrentUser() user: AuthUser, @Body() dto: InviteUserDto, @Req() req: Request) {
    return this.users.invite(requireEstate(user), user.userId, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Post("import")
  importCsv(@CurrentUser() user: AuthUser, @Req() req: Request) {
    return this.users.importCsv(requireEstate(user), user.userId, req.body as string, req.ip ?? "");
  }
}
EOF

cat > apps/api/src/users/users.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { UsersController } from "./users.controller";
import { UsersService } from "./users.service";
import { SmsModule } from "../auth/sms/sms.module";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
@Module({ imports: [SmsModule], controllers: [UsersController],
         providers: [UsersService, PrismaService, AuditService] })
export class UsersModule {}
EOF

# ── 6. Households ──
mkdir -p apps/api/src/households/dto

cat > apps/api/src/households/dto/household.dto.ts <<'EOF'
import { IsObject, IsOptional, IsString, IsUUID, Length } from "class-validator";
export class CreateHouseholdDto {
  @IsUUID() userId!: string;
  @IsUUID() unitId!: string;
  @IsOptional() @IsString() @Length(1, 40) relationship?: string;
  @IsOptional() @IsObject() permissions?: Record<string, boolean>;
}
export class UpdateHouseholdDto {
  @IsOptional() @IsString() relationship?: string;
  @IsOptional() @IsObject() permissions?: Record<string, boolean>;
}
EOF

cat > apps/api/src/households/households.service.ts <<'EOF'
import { ConflictException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { CreateHouseholdDto, UpdateHouseholdDto } from "./dto/household.dto";
@Injectable()
export class HouseholdsService {
  constructor(private audit: AuditService) {}
  async list(estateId: string, unitId?: string) {
    return withTenant(estateId, async (tx) => {
      const where: any = { estateId };
      if (unitId) where.unitId = unitId;
      return tx.householdMember.findMany({
        where,
        include: {
          user: { select: { id: true, name: true, phoneE164: true, role: true, status: true } },
          unit: { select: { id: true, block: true, label: true, displayName: true } }
        },
        orderBy: { createdAt: "desc" }
      });
    });
  }
  async create(estateId: string, actorId: string, dto: CreateHouseholdDto, ip: string) {
    const created = await withTenant(estateId, async (tx) => {
      const user = await tx.user.findFirst({ where: { id: dto.userId, estateId, deletedAt: null } });
      if (!user) throw new NotFoundException("User not found");
      const unit = await tx.unit.findFirst({ where: { id: dto.unitId, estateId, deletedAt: null } });
      if (!unit) throw new NotFoundException("Unit not found");
      const dupe = await tx.householdMember.findUnique({ where: { userId_unitId: { userId: dto.userId, unitId: dto.unitId } } });
      if (dupe) throw new ConflictException("Already a member");
      return tx.householdMember.create({
        data: { estateId, userId: dto.userId, unitId: dto.unitId,
                relationship: dto.relationship ?? "owner",
                permissions: dto.permissions ?? undefined }
      });
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "HOUSEHOLD_CREATED", entityType: "HouseholdMember", entityId: created.id, ip });
    return created;
  }
  async update(estateId: string, actorId: string, id: string, dto: UpdateHouseholdDto, ip: string) {
    const result = await withTenant(estateId, async (tx) => {
      const before = await tx.householdMember.findFirst({ where: { id, estateId } });
      if (!before) throw new NotFoundException("Membership not found");
      const after = await tx.householdMember.update({
        where: { id },
        data: { relationship: dto.relationship ?? undefined,
                permissions: dto.permissions ? { ...(before.permissions as any), ...dto.permissions } : undefined }
      });
      return { before, after };
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "HOUSEHOLD_UPDATED", entityType: "HouseholdMember", entityId: id,
                           before: result.before.permissions, after: result.after.permissions, ip });
    return result.after;
  }
  async remove(estateId: string, actorId: string, id: string, ip: string) {
    await withTenant(estateId, async (tx) => {
      const found = await tx.householdMember.findFirst({ where: { id, estateId } });
      if (!found) throw new NotFoundException("Membership not found");
      await tx.householdMember.delete({ where: { id } });
    });
    await this.audit.log({ estateId, actorId, actorRole: "ESTATE_ADMIN",
                           action: "HOUSEHOLD_DELETED", entityType: "HouseholdMember", entityId: id, ip });
    return { ok: true };
  }
}
EOF

cat > apps/api/src/households/households.controller.ts <<'EOF'
import { Body, Controller, Delete, Get, Param, Patch, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { HouseholdsService } from "./households.service";
import { CreateHouseholdDto, UpdateHouseholdDto } from "./dto/household.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";
@Controller("households")
export class HouseholdsController {
  constructor(private households: HouseholdsService) {}
  @Roles("ESTATE_ADMIN") @Get()
  list(@CurrentUser() user: AuthUser, @Query("unitId") unitId?: string) {
    return this.households.list(requireEstate(user), unitId);
  }
  @Roles("ESTATE_ADMIN") @Post()
  create(@CurrentUser() user: AuthUser, @Body() dto: CreateHouseholdDto, @Req() req: Request) {
    return this.households.create(requireEstate(user), user.userId, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Patch(":id")
  update(@CurrentUser() user: AuthUser, @Param("id") id: string, @Body() dto: UpdateHouseholdDto, @Req() req: Request) {
    return this.households.update(requireEstate(user), user.userId, id, dto, req.ip ?? "");
  }
  @Roles("ESTATE_ADMIN") @Delete(":id")
  remove(@CurrentUser() user: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.households.remove(requireEstate(user), user.userId, id, req.ip ?? "");
  }
}
EOF

cat > apps/api/src/households/households.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { HouseholdsController } from "./households.controller";
import { HouseholdsService } from "./households.service";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
@Module({ controllers: [HouseholdsController],
         providers: [HouseholdsService, PrismaService, AuditService] })
export class HouseholdsModule {}
EOF

# ── 7. Me ──
mkdir -p apps/api/src/me/dto

cat > apps/api/src/me/dto/me.dto.ts <<'EOF'
import { IsOptional, IsString, Length, Matches } from "class-validator";
export class UpdateMeDto {
  @IsOptional() @IsString() @Length(1, 120) name?: string;
  @IsOptional() @IsString() photoUrl?: string;
  @IsOptional() @IsString() language?: string;
}
export class CreateContactDto {
  @IsString() @Length(1, 120) name!: string;
  @IsString() @Matches(/^\+[1-9]\d{7,14}$/) phoneE164!: string;
  @IsOptional() @IsString() relationship?: string;
}
EOF

cat > apps/api/src/me/me.service.ts <<'EOF'
import { Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { UpdateMeDto, CreateContactDto } from "./dto/me.dto";
@Injectable()
export class MeService {
  async get(estateId: string, userId: string) {
    return withTenant(estateId, async (tx) => {
      const user = await tx.user.findFirst({
        where: { id: userId, estateId, deletedAt: null },
        select: { id: true, name: true, phoneE164: true, email: true,
                  role: true, status: true, photoUrl: true, language: true }
      });
      if (!user) throw new NotFoundException();
      const household = await tx.householdMember.findMany({
        where: { userId, estateId },
        include: { unit: { select: { id: true, block: true, label: true, displayName: true } } }
      });
      return { ...user, household };
    });
  }
  async update(estateId: string, userId: string, dto: UpdateMeDto) {
    return withTenant(estateId, async (tx) => {
      const user = await tx.user.findFirst({ where: { id: userId, estateId, deletedAt: null } });
      if (!user) throw new NotFoundException();
      return tx.user.update({
        where: { id: userId },
        data: { name: dto.name ?? undefined, photoUrl: dto.photoUrl ?? undefined, language: dto.language ?? undefined },
        select: { id: true, name: true, phoneE164: true, email: true,
                  role: true, status: true, photoUrl: true, language: true }
      });
    });
  }
  async listContacts(estateId: string, userId: string) {
    return withTenant(estateId, async (tx) =>
      tx.emergencyContact.findMany({ where: { userId, estateId }, orderBy: { name: "asc" } })
    );
  }
  async addContact(estateId: string, userId: string, dto: CreateContactDto) {
    return withTenant(estateId, async (tx) =>
      tx.emergencyContact.create({ data: { estateId, userId, name: dto.name,
                                           phoneE164: dto.phoneE164, relationship: dto.relationship } })
    );
  }
  async removeContact(estateId: string, userId: string, id: string) {
    return withTenant(estateId, async (tx) => {
      const c = await tx.emergencyContact.findFirst({ where: { id, userId, estateId } });
      if (!c) throw new NotFoundException();
      await tx.emergencyContact.delete({ where: { id } });
      return { ok: true };
    });
  }
}
EOF

cat > apps/api/src/me/me.controller.ts <<'EOF'
import { Body, Controller, Delete, Get, Param, Patch, Post } from "@nestjs/common";
import { MeService } from "./me.service";
import { UpdateMeDto, CreateContactDto } from "./dto/me.dto";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";
@Controller("me")
export class MeController {
  constructor(private me: MeService) {}
  @Get()
  get(@CurrentUser() user: AuthUser) { return this.me.get(requireEstate(user), user.userId); }
  @Patch()
  update(@CurrentUser() user: AuthUser, @Body() dto: UpdateMeDto) {
    return this.me.update(requireEstate(user), user.userId, dto);
  }
  @Get("contacts")
  listContacts(@CurrentUser() user: AuthUser) { return this.me.listContacts(requireEstate(user), user.userId); }
  @Post("contacts")
  addContact(@CurrentUser() user: AuthUser, @Body() dto: CreateContactDto) {
    return this.me.addContact(requireEstate(user), user.userId, dto);
  }
  @Delete("contacts/:id")
  removeContact(@CurrentUser() user: AuthUser, @Param("id") id: string) {
    return this.me.removeContact(requireEstate(user), user.userId, id);
  }
}
EOF

cat > apps/api/src/me/me.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { MeController } from "./me.controller";
import { MeService } from "./me.service";
import { PrismaService } from "../common/prisma/prisma.service";
@Module({ controllers: [MeController], providers: [MeService, PrismaService] })
export class MeModule {}
EOF

# ── 8. Wire AppModule ──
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
import { JwtAuthGuard } from "./auth/guards/jwt-auth.guard";
import { RolesGuard } from "./auth/guards/roles.guard";
@Module({
  imports: [PassportModule.register({ defaultStrategy: "jwt" }),
            AuthModule, EstatesModule, UnitsModule, UsersModule,
            HouseholdsModule, MeModule],
  providers: [
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: RolesGuard }
  ]
})
export class AppModule {}
EOF

# ── 9. Tests ──
cat > apps/api/test/m03.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import * as express from "express";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";

let app: INestApplication;
let prisma: PrismaService;
let jwt: JwtService;
let estateA: string, estateB: string;
let adminA: string, adminB: string, residentA: string;
let tokenAdminA: string, tokenAdminB: string, tokenResidentA: string;
const slugA = `est-a-${Date.now()}`, slugB = `est-b-${Date.now()}`;

beforeAll(async () => {
  const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
  app = mod.createNestApplication();
  app.setGlobalPrefix("api/v1");
  app.use(express.text({ type: ["text/csv", "text/plain"], limit: "4mb" }));
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.init();
  prisma = app.get(PrismaService);
  jwt = app.get(JwtService, { strict: false });

  const a = await request(app.getHttpServer()).post("/api/v1/estates")
    .send({ name: "Estate A", slug: slugA, adminPhone: "+2349111000001", adminName: "Admin A" }).expect(201);
  estateA = a.body.estateId; adminA = a.body.adminId;
  const b = await request(app.getHttpServer()).post("/api/v1/estates")
    .send({ name: "Estate B", slug: slugB, adminPhone: "+2349111000002", adminName: "Admin B" }).expect(201);
  estateB = b.body.estateId; adminB = b.body.adminId;

  const r = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    return tx.user.create({ data: { estateId: estateA, phoneE164: "+2349111000003", name: "Resident A", role: "RESIDENT", status: "ACTIVE" } });
  });
  residentA = r.id;

  const secret = process.env.JWT_ACCESS_SECRET!;
  const sign = (sub: string, eId: string, role: string) =>
    jwt.sign({ sub, estateId: eId, role, jti: `t-${sub}` }, { secret, expiresIn: "15m" });
  tokenAdminA = sign(adminA, estateA, "ESTATE_ADMIN");
  tokenAdminB = sign(adminB, estateB, "ESTATE_ADMIN");
  tokenResidentA = sign(residentA, estateA, "RESIDENT");
});

afterAll(async () => {
  await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    await tx.estate.deleteMany({ where: { id: { in: [estateA, estateB] } } });
  });
  await app.close();
});

describe("M3 / Estate signup", () => {
  it("creates estate + admin", async () => {
    const e = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.estate.findUnique({ where: { id: estateA } });
    });
    expect(e?.slug).toBe(slugA);
    expect((e?.settings as any).approvalTimeoutSeconds).toBe(120);
  });
  it("rejects duplicate slug", async () => {
    await request(app.getHttpServer()).post("/api/v1/estates")
      .send({ name: "Dup", slug: slugA, adminPhone: "+2349111000099", adminName: "X" }).expect(409);
  });
});

describe("M3 / Units CRUD + RBAC", () => {
  it("admin creates + lists units", async () => {
    await request(app.getHttpServer()).post("/api/v1/units")
      .set("Authorization", `Bearer ${tokenAdminA}`)
      .send({ block: "A", label: "1", displayName: "Block A, Flat 1" }).expect(201);
    const list = await request(app.getHttpServer()).get("/api/v1/units")
      .set("Authorization", `Bearer ${tokenAdminA}`).expect(200);
    expect(list.body).toHaveLength(1);
  });
  it("resident cannot create units", async () => {
    await request(app.getHttpServer()).post("/api/v1/units")
      .set("Authorization", `Bearer ${tokenResidentA}`)
      .send({ block: "X", label: "9", displayName: "X 9" }).expect(403);
  });
  it("resident can read units", async () => {
    await request(app.getHttpServer()).get("/api/v1/units")
      .set("Authorization", `Bearer ${tokenResidentA}`).expect(200);
  });
});

describe("M3 / Tenant isolation HTTP", () => {
  beforeAll(async () => {
    await request(app.getHttpServer()).post("/api/v1/units")
      .set("Authorization", `Bearer ${tokenAdminB}`)
      .send({ block: "B", label: "1", displayName: "Block B, Flat 1" }).expect(201);
  });
  it("admin A sees only A's units", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/units")
      .set("Authorization", `Bearer ${tokenAdminA}`).expect(200);
    expect(list.body.every((u: any) => u.estateId === estateA)).toBe(true);
  });
  it("admin A sees only A's users", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/users")
      .set("Authorization", `Bearer ${tokenAdminA}`).expect(200);
    expect(list.body.every((u: any) => u.phoneE164 !== "+2349111000002")).toBe(true);
  });
  it("cross-tenant PATCH returns 404", async () => {
    const bUnits = await request(app.getHttpServer()).get("/api/v1/units")
      .set("Authorization", `Bearer ${tokenAdminB}`).expect(200);
    await request(app.getHttpServer()).patch(`/api/v1/units/${bUnits.body[0].id}`)
      .set("Authorization", `Bearer ${tokenAdminA}`)
      .send({ displayName: "HACKED" }).expect(404);
  });
  it("/estates/me returns own", async () => {
    const r = await request(app.getHttpServer()).get("/api/v1/estates/me")
      .set("Authorization", `Bearer ${tokenAdminA}`).expect(200);
    expect(r.body.id).toBe(estateA);
  });
});

describe("M3 / Households", () => {
  it("links resident to unit", async () => {
    const units = await request(app.getHttpServer()).get("/api/v1/units")
      .set("Authorization", `Bearer ${tokenAdminA}`).expect(200);
    await request(app.getHttpServer()).post("/api/v1/households")
      .set("Authorization", `Bearer ${tokenAdminA}`)
      .send({ userId: residentA, unitId: units.body[0].id, relationship: "owner" }).expect(201);
    const hh = await request(app.getHttpServer()).get("/api/v1/households")
      .set("Authorization", `Bearer ${tokenAdminA}`).expect(200);
    expect(hh.body[0].user.id).toBe(residentA);
  });
});

describe("M3 / Me", () => {
  it("returns profile with household", async () => {
    const me = await request(app.getHttpServer()).get("/api/v1/me")
      .set("Authorization", `Bearer ${tokenResidentA}`).expect(200);
    expect(me.body.id).toBe(residentA);
    expect(me.body.household.length).toBe(1);
  });
  it("updates profile", async () => {
    const me = await request(app.getHttpServer()).patch("/api/v1/me")
      .set("Authorization", `Bearer ${tokenResidentA}`)
      .send({ name: "Renamed" }).expect(200);
    expect(me.body.name).toBe("Renamed");
  });
  it("adds + removes contact", async () => {
    const c = await request(app.getHttpServer()).post("/api/v1/me/contacts")
      .set("Authorization", `Bearer ${tokenResidentA}`)
      .send({ name: "Sister", phoneE164: "+2349111000099" }).expect(201);
    await request(app.getHttpServer()).delete(`/api/v1/me/contacts/${c.body.id}`)
      .set("Authorization", `Bearer ${tokenResidentA}`).expect(200);
  });
});

describe("M3 / 50-resident CSV import (acceptance A1)", () => {
  it("imports 50 residents", async () => {
    const header = "phone,name,role,block,label,displayName,relationship\n";
    const rows = Array.from({ length: 50 }, (_, i) =>
      `+23470000${String(i).padStart(4, "0")},Resident ${i + 1},RESIDENT,${i < 25 ? "C" : "D"},${(i % 25) + 1},"Block ${i < 25 ? "C" : "D"}, Flat ${(i % 25) + 1}",owner`
    );
    const res = await request(app.getHttpServer()).post("/api/v1/users/import")
      .set("Authorization", `Bearer ${tokenAdminA}`)
      .set("Content-Type", "text/csv")
      .send(header + rows.join("\n") + "\n").expect(201);
    expect(res.body.usersCreated).toBe(50);
    expect(res.body.householdsCreated).toBe(50);
  });
  it("re-import is idempotent", async () => {
    const csv = "phone,name,role,block,label,displayName,relationship\n+234700000001,Resident 1,RESIDENT,C,1,\"Block C, Flat 1\",owner\n";
    const res = await request(app.getHttpServer()).post("/api/v1/users/import")
      .set("Authorization", `Bearer ${tokenAdminA}`)
      .set("Content-Type", "text/csv").send(csv).expect(201);
    expect(res.body.usersCreated).toBe(0);
  });
});

describe("M3 / Auth required", () => {
  it("GET /units without token", async () => {
    await request(app.getHttpServer()).get("/api/v1/units").expect(401);
  });
  it("POST /estates public", async () => {
    await request(app.getHttpServer()).post("/api/v1/estates")
      .send({ name: "Pub", slug: `pub-${Date.now()}`, adminPhone: "+2349111000010", adminName: "P" }).expect(201);
  });
});
EOF

echo ""
echo "✅ m03.sh applied."
echo ""
echo "Run:"
echo "  pnpm install"
echo "  pnpm --filter @oikusnexus/api prisma:generate"
echo "  pnpm --filter @oikusnexus/api test"
echo ""
echo "Expect 5 isolation + 6 auth + 18 M3 tests = 29 green."
