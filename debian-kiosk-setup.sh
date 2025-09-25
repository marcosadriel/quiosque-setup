#!/bin/bash
set -euo pipefail

# Configurações básicas
USER_KIOSK="KioskDebian"
URL="https://monitoramento.vilhena.ifro.edu.br"
KEYBOARD="br-abnt2"      # ou "br-abnt2"
TIMEZONE="America/Boa_Vista" # ex: "America/Sao_Paulo"

echo "[WORKING] Atualizando sistema"
sudo apt update && sudo apt -y upgrade

echo "[WORKING] Instalando pacotes necessários"
sudo apt install -y --no-install-recommends \
  xserver-xorg x11-xserver-utils xinit \
  chromium chromium-l10n \
  matchbox-window-manager unclutter \
  vim jq curl wget plymouth

echo "[WORKING] Criando usuário kiosk (se não existir)"
if ! id "$USER_KIOSK" &>/dev/null; then
  sudo adduser --disabled-password --gecos "" "$USER_KIOSK"
fi

echo "[WORKING] Configurando autologin no tty1"
sudo mkdir -p /etc/systemd/system/getty@tty1.service.d
cat <<EOF | sudo tee /etc/systemd/system/getty@tty1.service.d/override.conf
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin $USER_KIOSK --noclear %I \$TERM
EOF

echo "[WORKING] Configurando startx automático no login do usuário"
cat <<'EOF' | sudo tee /home/$USER_KIOSK/.bash_profile
if [[ -z \$DISPLAY ]] && [[ \$(tty) == /dev/tty1 ]]; then
  startx
  logout
fi
EOF
sudo chown $USER_KIOSK:$USER_KIOSK /home/$USER_KIOSK/.bash_profile

echo "[WORKING] Configurando ambiente gráfico mínimo"
cat <<EOF | sudo tee /home/$USER_KIOSK/.xinitrc
#!/bin/sh
xset -dpms       # desativa economia de energia
xset s off       # desativa screensaver
unclutter -idle 0.5 -root &   # oculta mouse após inatividade
matchbox-window-manager -use_titlebar no &
chromium --noerrdialogs --disable-infobars --kiosk "$URL"
EOF
sudo chown $USER_KIOSK:$USER_KIOSK /home/$USER_KIOSK/.xinitrc
sudo chmod +x /home/$USER_KIOSK/.xinitrc

echo "[WORKING] Ajustando timezone e teclado"
echo "$TIMEZONE" | sudo tee /etc/timezone
sudo dpkg-reconfigure -f noninteractive tzdata
sudo localectl set-keymap "$KEYBOARD" || true

echo "[DONE] Instalação concluída."
echo "Reinicie a máquina e o kiosk abrirá em tela cheia no Chromium."
