# From oikusnexus/ root, after m10.sh completed:
chmod +x m11.sh m12.sh
./m11.sh && echo "✅ M11" && ./m12.sh && echo "✅ M12"

pnpm install

# API gates still must pass:
pnpm --filter @oikusnexus/api prisma:generate
pnpm --filter @oikusnexus/api lint
pnpm --filter @oikusnexus/api build
pnpm --filter @oikusnexus/api test

# Start the guard app:
cd apps/mobile-guard
EXPO_PUBLIC_API_URL=http://<YOUR_LAN_IP>:4000/api/v1 npx expo start
# Open in Expo Go. First screen is login.

# Start the resident app (separate terminal):
cd apps/mobile-resident
EXPO_PUBLIC_API_URL=http://<YOUR_LAN_IP>:4000/api/v1 npx expo start
