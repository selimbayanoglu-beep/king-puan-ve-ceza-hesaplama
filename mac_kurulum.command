#!/bin/bash
set -e

PROJECT_DIR="/Users/selim/Documents/king-puan-ve-ceza-hesaplama"
PLIST_PATH="$HOME/Library/LaunchAgents/com.king.puanlama.plist"
LOG_PATH="$PROJECT_DIR/server.log"
PYTHON_BIN="$(which python3)"
PORT=8890

echo "================================================================"
echo "👑 KING PUAN & CEZA HESAPLAMA — MAC SUNUCU & TAILSCALE KURULUMU"
echo "================================================================"
echo ""

# 1. Eski LaunchAgent veya 8890 portundaki süreci durdur
mkdir -p "$HOME/Library/LaunchAgents"
launchctl unload "$PLIST_PATH" 2>/dev/null || true

OLD_PIDS=$(lsof -ti :$PORT || true)
if [ -n "$OLD_PIDS" ]; then
  echo "🔄 Port $PORT üzerindeki eski süreç durduruluyor..."
  kill $OLD_PIDS 2>/dev/null || true
  sleep 1
fi

# 2. LaunchAgent plist dosyasını oluştur (Mac açılışında otomatik başlar)
cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.king.puanlama</string>
  <key>ProgramArguments</key>
  <array>
    <string>$PYTHON_BIN</string>
    <string>$PROJECT_DIR/server.py</string>
    <string>--no-browser</string>
  </array>
  <key>WorkingDirectory</key>
  <string>$PROJECT_DIR</string>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PORT</key>
    <string>$PORT</string>
    <key>PATH</key>
    <string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>$LOG_PATH</string>
  <key>StandardErrorPath</key>
  <string>$LOG_PATH</string>
</dict>
</plist>
EOF

launchctl load "$PLIST_PATH"
sleep 1

echo "✅ King sunucusu arka plan servisi olarak başlatıldı (Port: $PORT)."
echo "   (Bilgisayar yeniden başlasa bile otomatik çalışacaktır.)"
echo ""

# 3. Tailscale kontrolü ve bağlantısı
TS_BIN="/opt/homebrew/bin/tailscale"
if [ ! -x "$TS_BIN" ]; then
  TS_BIN="$(which tailscale 2>/dev/null || true)"
fi

if [ -n "$TS_BIN" ]; then
  echo "🌐 Tailscale kontrol ediliyor..."
  if ! "$TS_BIN" status >/dev/null 2>&1; then
    echo "⚠️  Tailscale bağlı görünmüyor veya servis başlatılmamış."
    echo "   Tailscale bağlantısı başlatılıyor (gerekirse Mac şifreniz istenebilir)..."
    sudo brew services start tailscale 2>/dev/null || true
    sleep 2
    "$TS_BIN" up || sudo "$TS_BIN" up || true
  fi
  TS_IP=$("$TS_BIN" ip -4 2>/dev/null | head -n 1 || true)
else
  TS_IP=""
fi

LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "127.0.0.1")

echo ""
echo "================================================================"
echo "🎉 KURULUM TAMAMLANDI! BAĞLANTI ADRESLERİ:"
echo "================================================================"
echo "💻 Bu Bilgisayarda:          http://localhost:$PORT"
echo "📶 Aynı Wi-Fi (Ev/Kafe):      http://$LOCAL_IP:$PORT"
if [ -n "$TS_IP" ]; then
  echo "🌐 Tailscale (Uzaktan/Mobil): http://$TS_IP:$PORT"
else
  echo "🌐 Tailscale IP:              Henüz alınamadı (oturum açtıktan sonra tekrar çalıştırın)"
fi
echo "================================================================"
echo ""
echo "Bu pencereyi kapatabilirsiniz. Sunucu arka planda çalışmaya devam eder."
read -n 1 -s -r -p "Çıkmak için bir tuşa basın..."
echo ""
