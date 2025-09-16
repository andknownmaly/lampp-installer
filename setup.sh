#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

XAMPP_VERSION="8.2.12"
XAMPP_URL="https://github.com/ApacheFriends/xampp/releases/download/${XAMPP_VERSION}/xampp-linux-x64-${XAMPP_VERSION}-0-installer.run"
ICON_URL="https://github.com/ApacheFriends/xampp/raw/master/xampp-web/img/xampp-logo.svg"
INSTALL_DIR="/opt/lampp"
DESKTOP_FILE="/usr/share/applications/xampp-control-panel.desktop"
ICON_DIR="/usr/share/icons/hicolor/scalable/apps"
ICON_FILE="${ICON_DIR}/xampp.svg"

if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Script ini harus dijalankan sebagai root. Gunakan sudo!${NC}"
    exit 1
fi


show_menu() {
    clear
    echo -e "${BLUE}"
    echo "╔═════════════════════════════════════╗"
    echo "║          XAMPP INSTALLER            ║"
    echo "╠═════════════════════════════════════╣"
    echo "║ 1. Download XAMPP                   ║"
    echo "║ 2. Install XAMPP                    ║"
    echo "║ 3. Repair XAMPP                     ║"
    echo "║ 4. Uninstall XAMPP                  ║"
    echo "║ 5. Keluar                           ║"
    echo "╚═════════════════════════════════════╝"
    echo -e "${NC}"
}

download_xampp() {
    echo -e "${YELLOW}Mengunduh XAMPP...${NC}"

    if [ -f "xampp.run" ]; then
        echo -e "${YELLOW}File installer sudah ada.${NC}"
        read -p "Apakah Anda ingin mengunduh ulang? (y/N): " choice
        if [[ ! $choice =~ ^[Yy]$ ]]; then
            return
        fi
        rm -f "xampp.run"
    fi

    wget --show-progress -q "$XAMPP_URL" -o "xampp.run"
    if [ $? -eq 0 ]; then
        chmod +x "xampp.run"
        echo -e "${GREEN}Unduhan berhasil!${NC}"
    else
        echo -e "${RED}Gagal mengunduh XAMPP.${NC}"
        exit 1
    fi

    echo -e "${YELLOW}Mengunduh icon...${NC}"
    mkdir -p "$ICON_DIR"
    wget -q "$ICON_URL" -O "$ICON_FILE"
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Unduhan icon berhasil!${NC}"
    else
        echo -e "${YELLOW}Gagal mengunduh icon, menggunakan icon alternatif.${NC}"
        echo '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
        <rect x="5" y="5" width="38" height="38" fill="#fb7a24" rx="3"/>
        <text x="24" y="30" text-anchor="middle" fill="white" font-family="Arial, sans-serif" font-size="16">XAMPP</text>
        </svg>' > "$ICON_FILE"
    fi
}

install_xampp() {
    echo -e "${YELLOW}Menginstall XAMPP...${NC}"

    if [ ! -f "xampp-linux-x64-${XAMPP_VERSION}-0-installer.run" ]; then
        echo -e "${RED}File installer tidak ditemukan. Silakan download terlebih dahulu.${NC}"
        read -p "Apakah Anda ingin mengunduhnya sekarang? (Y/n): " choice
        if [[ $choice =~ ^[Nn]$ ]]; then
            return
        fi
        download_xampp
    fi

    ./xampp.run --mode unattended
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Installasi berhasil!${NC}"

        create_desktop_shortcut
    else
        echo -e "${RED}Installasi gagal!${NC}"
        exit 1
    fi
}

create_desktop_shortcut() {
    echo -e "${YELLOW}Membuat desktop shortcut...${NC}"
    
    cat > "$DESKTOP_FILE" << EOF
[Desktop Entry]
Version=1.0
Name=XAMPP Control Panel
Comment=Start/Stop XAMPP servers
Exec=gksudo /opt/lampp/manager-linux-x64.run
Icon=xampp
Terminal=false
Type=Application
Categories=Development;
EOF

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Desktop shortcut berhasil dibuat!${NC}"
        echo -e "${BLUE}Shortcut tersedia di menu aplikasi Anda.${NC}"
    else
        echo -e "${YELLOW}Gagal membuat desktop shortcut.${NC}"
    fi
}

repair_xampp() {
    echo -e "${YELLOW}Memperbaiki XAMPP...${NC}"

    if [ ! -d "$INSTALL_DIR" ]; then
        echo -e "${RED}XAMPP tidak ditemukan. Silakan install terlebih dahulu.${NC}"
        return
    fi

    if pgrep -x "apache" > /dev/null || pgrep -x "mysql" > /dev/null || pgrep -x "proftpd" > /dev/null; then
        echo -e "${YELLOW}Menghentikan layanan XAMPP...${NC}"
        "$INSTALL_DIR"/lampp stop
    fi

    echo -e "${YELLOW}Memperbaiki permissions...${NC}"
    chown -R root:root "$INSTALL_DIR"
    chmod -R 755 "$INSTALL_DIR"

    chmod 777 "$INSTALL_DIR/htdocs"
    chmod 777 "$INSTALL_DIR/tmp"
    chmod 777 "$INSTALL_DIR/var/mysql"
    chmod 777 "$INSTALL_DIR/var/proftpd"
    
    echo -e "${GREEN}Proses perbaikan selesai!${NC}"
}

uninstall_xampp() {
    echo -e "${YELLOW}Menghapus XAMPP...${NC}"

    if [ ! -d "$INSTALL_DIR" ]; then
        echo -e "${RED}XAMPP tidak ditemukan.${NC}"
        return
    fi

    read -p "Apakah Anda yakin ingin menghapus XAMPP? (y/N): " choice
    if [[ ! $choice =~ ^[Yy]$ ]]; then
        return
    fi

    if pgrep -x "apache" > /dev/null || pgrep -x "mysql" > /dev/null || pgrep -x "proftpd" > /dev/null; then
        echo -e "${YELLOW}Menghentikan layanan XAMPP...${NC}"
        "$INSTALL_DIR"/lampp stop
    fi

    rm -rf "$INSTALL_DIR"

    rm -f "$DESKTOP_FILE"

    rm -f "$ICON_FILE"
    
    echo -e "${GREEN}XAMPP berhasil dihapus!${NC}"
}

while true; do
    show_menu
    read -p "Pilih opsi [1-5]: " option
    case $option in
        1)
            download_xampp
            ;;
        2)
            install_xampp
            ;;
        3)
            repair_xampp
            ;;
        4)
            uninstall_xampp
            ;;
        5)
            echo -e "${BLUE}Terima kasih!${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}Pilihan tidak valid!${NC}"
            ;;
    esac
    read -p "Tekan Enter untuk melanjutkan..."
done