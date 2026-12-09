# iCalc — iOS 计算器（自用）

一个 SwiftUI 写的 iPhone 计算器，包含加减乘除、±、%、连续等号、退格、千分位、除零报错、按键触感反馈。

**关键前提：ipa 是编译产物，Windows 上无法编译。** 下面第一条路用 GitHub 的免费 macOS 机器帮你编译，全程在浏览器里点，不需要 Mac、不需要装 git。

---

## 路线 A：GitHub Actions 云端出 ipa（推荐）

### 1. 建仓库并上传
1. 登录 GitHub，右上角 `+` → `New repository`，名字随便（如 `icalc`），选 **Public**（公有仓库用 macOS 机器不扣免费额度），`Create repository`。
2. 进入新仓库，点 `uploading an existing file`（或 Add file → Upload files）。
3. 打开本机目录 `iCalc`，**把里面的内容（不是 iCalc 这一层文件夹）全选拖进去**：
   - `project.yml`
   - `Config/`
   - `iCalc/`
   - `.github/`
   - `.gitignore`、`build_mac.sh`、`README.md`

   > `.github` 是隐藏目录：Windows 资源管理器里勾选"查看 → 显示 → 隐藏的项目"才看得见。如果拖不进去，见下面「路线 A 的备选」。
4. 底部 `Commit changes`。

### 2. 触发编译
1. 仓库顶部 `Actions` 标签页 → 左侧 `Build IPA` → 右侧 `Run workflow` → 绿色按钮。
2. 等 3～6 分钟，出现绿色对勾即成功。
3. 点进这次运行，页面底部 `Artifacts` → 下载 `iCalc-ipa`，得到 `iCalc-ipa.zip`，解压里面就是 **`iCalc-unsigned.ipa`**。

> 首次用 Actions 会弹一句 "Workflows aren't being run on this repository"，点 `I understand my workflows, go ahead and enable them` 即可。

### 路线 A 的备选：`.github` 传不上去
在仓库页面 `Add file → Create new file`，文件名输入 `.github/workflows/build-ipa.yml`（打 `/` 会自动建目录），把本地这个文件的内容全文粘贴进去，Commit。其余文件用 Upload 拖进去即可。

---

## 路线 B：有 Mac 时本地构建

```bash
cd iCalc
brew install xcodegen      # 只需一次
chmod +x build_mac.sh
./build_mac.sh             # 产物：iCalc/out/iCalc-unsigned.ipa
```

想在 Xcode 里直接真机运行（不产 ipa）：`xcodegen generate` → 打开 `iCalc.xcodeproj` → Signing 里选你的 Apple ID → 连手机点运行。

---

## 把 ipa 装到 iPhone（Windows 上操作）

1. Windows 装 **Sideloadly**（sideloadly.io，免费），另需装 iTunes（或 Apple Devices 应用）以提供驱动。
2. iPhone 用数据线连电脑，解锁并点"信任此电脑"。
3. Sideloadly 里：
   - `IPA` 选下载好的 `iCalc-unsigned.ipa`
   - `Apple ID` 填你的普通 Apple ID（免费账号即可）
   - 点 `Start`，按提示输入密码（会发给苹果验证，不经过第三方）
4. 手机第一次打开会提示"未受信任的开发者"：设置 → 通用 → VPN与设备管理 → 点你的 Apple ID → 信任。
5. iOS 16 及以上还需要：设置 → 隐私与安全性 → **开发者模式** → 打开并重启手机。

### 免费 Apple ID 的限制（绕不过去）
- 签名 **7 天过期**，到期 App 打不开，需要重新用 Sideloadly 签一次（1 分钟）。
- 同时最多 3 个自签 App、每台设备最多 10 个 App ID（每周）。
- 想彻底免续签：Apple Developer Program 688 元/年，同样走这条路装，签名有效期 1 年；或用 TestFlight 自测（需付费账号 + 上传到 App Store Connect）。

---

## 工程结构

```
iCalc/
├─ project.yml                  XcodeGen 工程定义（真 .xcodeproj 由它生成，不提交）
├─ Config/Info.plist            App 配置：竖屏、深色、中文名"计算器"
├─ iCalc/
│  ├─ App/iCalcApp.swift        入口
│  ├─ Logic/CalculatorEngine.swift  计算状态机（Decimal 运算，无浮点误差）
│  ├─ UI/CalculatorView.swift   界面布局
│  ├─ UI/CalcKey.swift          按键样式 + 触感反馈
│  ├─ UI/Palette.swift          配色
│  └─ Resources/Assets.xcassets App 图标（1024，琥珀底等号）
├─ .github/workflows/build-ipa.yml  云端编译流水线
├─ build_mac.sh                 本地 Mac 一键构建
└─ _build/make_icon.py          图标生成脚本（可重新生成图标）
```

## 想改的地方

| 想改什么 | 改哪里 |
| --- | --- |
| Bundle ID（装第二个 App 时必需） | `project.yml` 里 `PRODUCT_BUNDLE_IDENTIFIER`，换成 `com.你的名字.icalc` |
| App 名字 | `Config/Info.plist` 的 `CFBundleDisplayName` |
| 配色 | `iCalc/UI/Palette.swift` |
| 显示最大位数（现为 12 位） | `CalculatorEngine.swift` 里 `digitCount(entry) < 12` |
| 按键圆角、字号 | `CalcKey.swift` 的 `cornerRadius`、`fontSize` |

## 常见失败

- **Actions 报 `xcodegen: command not found`**：`brew install xcodegen` 那步失败，重跑一次即可。
- **报 Signing 相关错误**：流水线已强制关闭签名，若仍报错，检查是否漏了 `CODE_SIGNING_ALLOWED=NO` 这几行。
- **Sideloadly 报 `Provision.cpp:266` 或 `hpp` 错误**：Apple ID 密码错误或二次验证未通过，重新登录；企业账号需走 App 专用密码。
- **安装后闪退**：多半是 iOS 版本低于 16 或未开启开发者模式。