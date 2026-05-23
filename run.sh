#!/bin/bash
# StackNotes Run Script
# Provides an interactive menu to run the Flutter app on different platforms.

# Add known Flutter SDK path to PATH if flutter is not available
if ! command -v flutter &> /dev/null; then
    if [ -d "/media/bbin/MY UNIVERSE/DEV/SDK/flutter/bin" ]; then
        export PATH="$PATH:/media/bbin/MY UNIVERSE/DEV/SDK/flutter/bin"
    fi
fi

GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${CYAN}=======================================${NC}"
echo -e "${CYAN}       StackNotes Runner Utility       ${NC}"
echo -e "${CYAN}=======================================${NC}"
echo ""

print_menu() {
    echo -e "${YELLOW}Select a platform to run:${NC}"
    echo "1) Android"
    echo "2) iOS"
    echo "3) Web (Chrome)"
    echo "4) Linux / Desktop"
    echo "5) Clean Project"
    echo "6) Update Packages"
    echo "q) Quit"
    echo ""
}

while true; do
    print_menu
    read -p "Enter your choice: " choice
    case $choice in
        1) 
            echo -e "${BLUE}Running Android...${NC}"
            DEVICE=$(flutter devices 2>/dev/null | grep "android-" | awk -F'•' 'NR==1 {print $2}' | tr -d ' ')
            if [ -n "$DEVICE" ]; then flutter run -d "$DEVICE"; else echo -e "${RED}No Android device found!${NC}"; fi
            ;;
        2) 
            echo -e "${BLUE}Running iOS...${NC}"
            DEVICE=$(flutter devices 2>/dev/null | grep -i "ios" | awk -F'•' 'NR==1 {print $2}' | tr -d ' ')
            if [ -n "$DEVICE" ]; then flutter run -d "$DEVICE"; else echo -e "${RED}No iOS device found!${NC}"; fi
            ;;
        3) echo -e "${BLUE}Running Web...${NC}"; flutter run -d chrome ;;
        4) echo -e "${BLUE}Running Linux/Desktop...${NC}"; flutter run -d linux ;;
        5) echo -e "${YELLOW}Cleaning project...${NC}"; flutter clean ;;
        6) echo -e "${YELLOW}Updating packages...${NC}"; flutter pub upgrade ;;
        q|Q) echo "Exiting..."; exit 0 ;;
        *) echo -e "${RED}Invalid option. Please try again.${NC}" ;;
    esac
    echo ""
    echo -e "${CYAN}---------------------------------------${NC}"
done
