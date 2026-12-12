# fastlane configuration — dipakai CI cloud (GitHub Actions / Codemagic).

# Server Apple bila berbeda (default US).
# Ekspor lane: options-nya dibaca dari variabel lingkungan CI.

# Jenis signing default: development (uji device) — ubah ke appstore untuk produksi.
EXPORT_METHOD = ENV["EXPORT_METHOD"] || "development"

# Repository git privat untuk sertifikat & profiles (fastlane match).
# Bila repo belum disiapkan, pakai "match_import" dari secrets CI.
MATCH_GIT_URL = ENV["MATCH_GIT_URL"] || ""

# Identitas tim Apple Developer (opsional, digunakan bila DEVELOPMENT_TEAM tersedia).
DEVELOPMENT_TEAM = ENV["DEVELOPMENT_TEAM"] || ""
