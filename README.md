# Oikus Nexus

**Home of connectivity and smarter security.**

Oikus Nexus connects residents, gate officers and estate managers in one place. Residents can invite visitors from home, guards can verify passes at the gate, and managers can review entry and exit records from a web dashboard.

The platform also brings maintenance requests, emergency alerts, estate dues and community updates into the same system. It is designed for gated communities, apartment complexes and residential estates with staffed entrances.

[Android releases](https://github.com/danieldreamworks144-creator/oikus_nexus/releases) · [Build history](https://github.com/danieldreamworks144-creator/oikus_nexus/actions) · [Release manifest](./nexus-release.json)

## From invitation to checkout

1. **Before arrival**, a resident creates a visitor pass and shares the QR code and six-digit gate code with their guest.
2. **At the gate**, the guard scans the QR code or enters the code manually, then checks the visitor details. For a walk-in, the guard can request approval from the resident.
3. **During the visit**, the guard records entry and can see who is still inside.
4. **On departure**, the guard checks the visitor out. Management can review the visit in the dashboard.

A visitor pass is separate from a resident’s account setup code. Guests do not need the resident’s sign-in details.

## Three ways to use Nexus

### Resident · Android

- **Access:** Schedule or cancel guest passes, respond to walk-in requests, and manage household vehicles and staff access hours.
- **Safety:** Report incidents, raise an emergency alert and contact estate security or management.
- **Daily services:** Track parcels, request repairs, reserve facilities and review dues and receipts.
- **Community:** Read notices, vote in polls, respond to events and browse the neighbourhood marketplace.

### Guard · Android

- **Gate operations:** Verify passes, register walk-ins, record arrivals and departures, and log deliveries.
- **Shift management:** Check in for duty, record patrol checkpoints and leave handover notes for the next shift.
- **Incident response:** Acknowledge alerts, share position updates and communicate with residents and management.

### Estate management · Web

- **Administration:** Onboard residents and guards, link households to units and manage permissions.
- **Security:** Review gate activity, monitor incidents and inspect guard check-ins on the estate map.
- **Operations:** Track service requests, review charges and payments, publish announcements and prepare management reports.

## Getting started

1. Open [GitHub Releases](https://github.com/danieldreamworks144-creator/oikus_nexus/releases) and select a published Android release.
2. Download **Oikus-Resident.apk** for a resident or **Oikus-Guard.apk** for a gate officer. Both files are listed under **Assets**.
3. Open the APK from **Files → Internal storage → Download** on your Android phone. Use the setup details issued by your estate administrator.

Estate managers use the web dashboard provided by their estate. There is no separate Admin APK.

## Pilot status

Available features depend on the installed build, the estate’s configuration and the user’s role. Voice calling, background notifications and emergency alert delivery should be tested on the estate’s devices and network before operational use. The 3D map requires an estate layout. In an immediate emergency, contact local emergency services directly.

## Repository guide

- [Application bootstrap](./oikusnexus-bootstrap.sh) and the numbered milestone scripts generate and update the application source.
- [GitHub workflows](./.github/workflows/) contain the build automation used to prepare Android releases.
- [Release manifest](./nexus-release.json) records the published build number, source commit and SHA-256 checksums for the Resident and Guard APKs.
