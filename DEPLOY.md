# Deploy Smart Scheduler ke Vercel

Aplikasi Flutter (web) yang talks ke backend CALA di
`https://<backend>.vercel.app/api`.

Repo ini sudah punya remote GitHub sendiri
(`ArkanCalandra/scheduler-ai`), jadi cukup push perubahan ke repo itu.

## 1. Push

```bash
cd "1. smart scheduler"
git add -A
git commit -m "feat: auth per-user, sync JSON, admin CRUD, web deploy"
git push
```

## 2. Import ke Vercel

1. Vercel → **Add New → Project → Import** repo `scheduler-ai`.
2. **Root Directory**: biarkan apa adanya.
3. **Framework Preset**: **Other**.
4. Build & output sudah diatur di `vercel.json`:
   - Build Command: `bash ./build_web.sh`
   - Output Directory: `build/web`

`build_web.sh` mengunduh Flutter SDK 3.41.7 ke cache `/tmp` (Vercel tidak
menyediakan Flutter), lalu `flutter build web --release`. Cache SDK dipakai ulang
antar build.

## 3. Environment variables

Tambahkan di **Settings → Environment Variables**:

| Variable | Nilai |
|---|---|
| `API_BASE_URL` | `https://<nama-project-backend>.vercel.app/api` |
| `FLUTTER_VERSION` | `3.41.7` (opsional, sudah jadi default) |

`API_BASE_URL` diteruskan ke Dart lewat
`--dart-define=API_BASE_URL=...`.

## 4. Deploy

Deploy otomatis setelah push. Cek `https://<nama-project>.vercel.app`.

## Catatan

- `web/manifest.json` berisi `shortcuts` untuk shortcut Android (tekan lama ikon)
  dan iOS (Tambahkan ke Layar Utama).
- Shortcut membuka `?action=add` (buat jadwal) atau `?action=list` (daftar jadwal),
  ditangani di `lib/screens/chat_screen.dart`.
- Notifikasi lokal (Android/iOS) tetap dipakai untuk pengingat jadwal; di web
  notifikasi aplikasi digantikan pengingat browser.
- `GEMINI_API_KEY` **tidak** dipakai di client lagi. Semua panggilan AI lewat
  backend (`/api/ai/chat`).

## Build lokal

```bash
flutter build web --release --dart-define=API_BASE_URL=http://localhost:4000/api
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:4000/api
```

## Akun demo

| Username | Password |
|---|---|
| `guest` | `guest123` |
| `admin` | `admin123` |
