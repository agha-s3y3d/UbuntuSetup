# 🚀 AghaSeyedSetup v1.0

**یک اسکریپت Bash حرفه‌ای برای تبدیل یک سیستم خام Ubuntu/Kubuntu به محیط توسعه شخصی**

> Transform a fresh Ubuntu/Kubuntu 24.04+ system into a fully configured development environment with one command.

[![Bash](https://img.shields.io/badge/Bash-5.0+-brightgreen.svg)](https://www.gnu.org/software/bash/)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04+-orange.svg)](https://ubuntu.com/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

---

## 📋 نیازمندی‌ها (Requirements)

### سیستم (System)
- **OS**: Ubuntu 24.04+ یا Kubuntu 24.04+
- **User**: حساب معمولی (نه root)
- **Sudo Access**: نیاز به اجازه sudo
- **Internet**: اتصال فعال به اینترنت

### سخت‌افزار (Hardware)
- حداقل 4GB RAM
- حداقل 2GB فضای خالی در دیسک

---

## ✨ ویژگی‌ها (Features)

### 📦 نصب خودکار

#### بسته‌های سیستمی
```
git, curl, wget, zip, unzip, build-essential, make, gcc
python3, python3-pip, python3-venv
fish, ripgrep, fd-find, fzf, bat, eza, xclip
```

#### ابزارهای دیولوپری
- **Node.js**: LTS via NVM
- **Neovim**: آخرین نسخه (AppImage)
- **Starship**: پرامپت جدید
- **zoxide**: جستجوی سریع دایرکتوری
- **JetBrainsMono Nerd Font**: فونت ترمینال

#### تنظیم‌ها
- **Shell**: Fish به عنوان default
- **Config**: Neovim + Lazy.nvim + Mason
- **Aliases**: `ls`, `ll`, `cat`, `fd`

### 🛡️ حفاظت داده‌ها

- **Automatic Backups**: تمام کانفیگ‌های قدیمی قبل از تغییر ذخیره می‌شوند
  - `~/.config/nvim.backup-2026-07-17-20-35`
  - `~/.config/fish/config.fish.backup-2026-07-17-20-35`
- **Dry-Run Mode**: پیش‌نمایش تغییرات بدون اجرا
- **Detailed Logging**: تمام خروجی در `install.log`

### 🎛️ حالت‌های مختلف

| حالت | دستور | توضیح |
|------|--------|--------|
| **Interactive** | `./install.sh` | سؤال از کاربر برای هر مرحله |
| **Auto** | `./install.sh --yes` | تمام سؤال‌ها را خودکار تأیید کند |
| **Preview** | `./install.sh --dry-run` | پیش‌نمایش بدون تغییر |
| **Skip Shell** | `./install.sh --skip-shell` | تغییر Shell را نادیده بگیر |

---

## 🚀 شروع سریع (Quick Start)

### 1️⃣ دانلود
```bash
git clone https://github.com/AghaSeyedSetup/setup.git
cd AghaSeyedSetup
chmod +x install.sh uninstall.sh
```

### 2️⃣ اجرا
```bash
# نحوه اول: تعاملی (Interactive)
./install.sh

# نحوه دوم: خودکار
./install.sh --yes

# نحوه سوم: پیش‌نمایش
./install.sh --dry-run
```

### 3️⃣ بعد از نصب
```bash
# خروج و دوباره ورود (یا restart)
exit
```

---

## 📝 ساختار پروژه

```
AghaSeyedSetup/
│
├── install.sh              # اسکریپت نصب اصلی
├── uninstall.sh            # اسکریپت حذف
├── README.md               # این فایل
│
└── nvim/                   # تنظیم‌های Neovim
    ├── init.lua
    ├── lazy-lock.json
    ├── lua/
    │   ├── config/
    │   └── plugins/
    └── ...
```

---

## 🔧 تنظیم‌های مفصل

### Shell تغییر (Change Shell)

```bash
# تغییر دستی
chsh -s /usr/bin/fish

# بازگشت به bash
chsh -s /bin/bash
```

### فونت ترمینال (Terminal Font)

1. تنظیمات ترمینال را باز کنید
2. Font را به **JetBrainsMono Nerd Font** تغییر دهید
3. Size: 11-12pt

### Alias ها

Fish config میں خودکار اضافه می‌شوند:

```fish
alias ls="eza"
alias ll="eza -la"
alias cat="bat"
alias fd="fdfind"  # اگر fd-find نصب است
```

---

## 📊 پروسه نصب

```
Step 1/12   System Packages           ████░░░░░░░░░░░░░░░░  8%
Step 2/12   Node.js via NVM          ████████░░░░░░░░░░░░ 16%
Step 3/12   Starship Prompt          ████████████░░░░░░░░ 25%
Step 4/12   zoxide                   ████████████████░░░░ 33%
Step 5/12   Neovim Installation      ████████████████████ 41%
Step 6/12   JetBrainsMono Font       ███████████████████░ 50%
Step 7/12   Fish Shell               ██████████████████░░ 58%
Step 8/12   Fish Configuration       ████████████████████ 66%
Step 9/12   Neovim Config            ███████████████████░ 75%
Step 10/12  Lazy Plugins             ██████████████████░░ 83%
Step 11/12  Mason Tools              ████████████████████ 91%
Step 12/12  Cleanup                  ████████████████████ 100%

Installation Completed Successfully! 🎉
```

---

## 🔍 Logging

### Log File

تمام خروجی در `install.log` ذخیره می‌شود:

```bash
cat install.log
tail -f install.log  # real-time
grep ERROR install.log  # فقط خطاها
```

### Log Format

```
[INFO] Installing JetBrainsMono Nerd Font
[DRY-RUN] Would install JetBrainsMono Nerd Font
[ OK ] Font Installed
[WARN] This is a warning
[ERR ] Something went wrong
```

---

## ❌ حذف (Uninstall)

### مؤدبانه (Interactive)
```bash
./uninstall.sh
```

### قطعی (Force)
```bash
./uninstall.sh --force
```

### بازگشت Backup
```bash
./uninstall.sh --restore
```

### پیش‌نمایش
```bash
./uninstall.sh --dry-run
```

### موارد حفظ‌شده

اسکریپت حذف این موارد را نگاه می‌دارد:
- بسته‌های سیستم (eza, bat, fish, etc.)
- GitHub CLI، Docker و سایر ابزارها
- تنها تنظیم‌های شخصی حذف می‌شوند

---

## 🐛 خطاییابی (Troubleshooting)

### مشکل: "Permission denied"
```bash
chmod +x install.sh uninstall.sh
```

### مشکل: "No internet connection"
- اتصال خود را بررسی کنید
- اسکریپت خودکار هر 5 ثانیه دوباره بررسی می‌کند

### مشکل: "nvim folder not found"
```bash
# nvim/ دایرکتوری را در همان جایی که install.sh است قرار دهید
ls -la nvim/
```

### مشکل: NVM خطا می‌دهد
```bash
# دستی نصب کنید
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
nvm install --lts
```

### بررسی Log
```bash
cat install.log
# یا
tail -50 install.log
```

---

## 🎯 مثال‌های عملی (Examples)

### نصب معمول
```bash
cd ~/AghaSeyedSetup
./install.sh
# سؤالات را جواب دهید
# منتظر بمانید...
# موفق شد! 🎉
```

### نصب صامت (CI/CD)
```bash
./install.sh --yes --dry-run  # پیش‌نمایش
./install.sh --yes            # اجرا واقعی
```

### بازگردانی تنظیم
```bash
./uninstall.sh --restore
# سؤالات را جواب دهید
# قدیمی‌ها بازگردانده شدند ✓
```

---

## 📚 درباره‌ی اجزا (Component Details)

### 🐠 Fish Shell
- **ویژگی**: فونت رنگی، پیشنهادات خودکار
- **تنظیم**: `~/.config/fish/config.fish`
- **Plugins**: Starship + zoxide یکپارچه

### 🚀 Starship
- **تابع**: Prompt سریع و قابل تنظیم
- **کانفیگ**: `~/.config/starship.toml`

### 🗂️ zoxide
- **تابع**: جستجوی سریع دایرکتوری (`z foldername`)
- **بهتر**: `cd` خیلی سریع‌تر

### 📝 Neovim
- **نسخه**: آخرین (0.10+)
- **Package Manager**: Lazy.nvim
- **LSP Manager**: Mason
- **Config**: `~/.config/nvim/`

---

## 🔐 نکات امنیتی (Security)

- ⚠️ **اجرا نکنید** به عنوان root
- 🔒 Keystore برای APK signing ایجاد نشود (فقط استفاده)
- 🌐 فقط از URL های معتبر دانلود می‌کند
- 💾 قبل از حذف، backup تهیه می‌کند

---

## 📞 کمک و پشتیبانی

### مسائل (Issues)
```
https://github.com/AghaSeyedSetup/setup/issues
```

### بهبودها (Feature Requests)
```
https://github.com/AghaSeyedSetup/setup/discussions
```

### بگ رپورت
```bash
# لاگ را کاپی کنید
cat install.log

# یا
tail -100 install.log > error.log

# و Issue بسازید
```

---

## 🗺️ نقشه‌ی راه (Roadmap)

### v1.1 (پیش‌رو)
- [ ] Docker & Docker Compose
- [ ] Lazygit
- [ ] btop (System Monitor)
- [ ] tmux (Terminal Multiplexer)
- [ ] yazi (File Manager)

### v2.0 (آینده)
```bash
./install.sh --profile

# انتخاب کنید:
# 1. Minimal     (فقط ضروری‌ها)
# 2. Developer   (Web Dev)
# 3. LPIC        (System Admin)
# 4. React Native (Mobile)
# 5. Full        (همه چیز)
```

---

## 📄 مجوز (License)

MIT License - ببینید `LICENSE` فایل

---

## ✍️ نویسنده (Author)

**AghaSeyed** - Personal Dev Setup

---

## 🎓 منابع (Resources)

- [Neovim Docs](https://neovim.io/)
- [Fish Shell](https://fishshell.com/)
- [Starship](https://starship.rs/)
- [NVM](https://github.com/nvm-sh/nvm)
- [Ubuntu Docs](https://ubuntu.com/support)

---

## 💝 سپاس‌گزاری (Credits)

- **Nerd Fonts**: برای JetBrainsMono Nerd Font
- **Linux Community**: برای تمام ابزارهای عالی

---

<div align="center">

### 🚀 آماده‌ای برای توسعه‌ای قدرتمند؟

**Happy Coding! 😎**

[⭐ اگر مفید بود، ستاره بدهید!](https://github.com/AghaSeyedSetup/setup)

</div>

---

## اطلاعات اضافی

### مسیرهای مهم
```
📁 ~/.config/nvim        → Neovim configuration
📁 ~/.config/fish        → Fish configuration
📁 ~/.local/share/fonts  → نصب‌شده فونت‌ها
📁 ~/.nvm                → Node Version Manager
📝 install.log           → نسخه اول log فایل
📝 uninstall.log         → حذف log فایل
```

### دستورات مفید
```bash
# تست اینترنت
ping -c 1 8.8.8.8

# بررسی نسخه‌ها
git --version
node -v
npm -v
python3 --version
fish --version
nvim --version
starship --version

# بررسی Shell
echo $SHELL

# بررسی Alias ها
alias

# باز کردن Neovim
nvim

# بررسی Plugins
nvim +'Lazy'

# بررسی Mason
nvim +Mason
```

### راه‌اندازی اولیه

```bash
# اگر Shell تغییر نکرد، دستی انجام دهید
chsh -s /usr/bin/fish
exit

# ترمینال جدید باز کنید
# یا
source ~/.config/fish/config.fish

# اگر NVM کار نکرد
source ~/.nvm/nvm.sh

# آپدیت کنید
starship config
zoxide query -l
```

---

**نسخه 1.0** - تاریخ: 2026-07-17

