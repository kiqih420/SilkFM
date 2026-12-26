<p align="center">
  <img src="assets/icon.png" width="96" height="96" alt="SilkFM" />
</p>

<h1 align="center">SilkFM</h1>

<p align="center">
  极简低占用 macOS 原生网易云音乐播放器（Rust 核心 + SwiftUI 原生界面）<br/>
  <code>~5 MB</code> 体积 · <code>~35–75 MB</code> 内存 · <code>0%</code> 闲置 CPU · 单进程零 WebKit / Electron
</p>

---

## 界面预览

| 漫游主页（雅致红白） | 沉浸式双语歌词页 |
| :---: | :---: |
| ![SilkFM 漫游主页](assets/home.jpg) | ![SilkFM 沉浸式歌词页](assets/lyrics.jpg) |

---

## 有什么功能

- **网易云登录**：App 扫码登录 & Cookie（`MUSIC_U`）登录，会话保存在本机，重启自动保持登录，显示头像与 VIP 标识
- **私人漫游（FM）**：随机推荐与封面卡片、播完自动续杯
- **喜欢与歌单**：同步「我喜欢的音乐」红心歌单，以及所有自建歌单与收藏歌单
- **搜索**：搜索歌曲、歌手、专辑，点歌即播
- **播放与歌词**：
  - `AVPlayer` 流式秒播、极细可拖拽进度条与音量条、红心收藏
  - 沉浸式双语滚动歌词（动态封面模糊底色、译文开关、悬停高亮、点歌词跳转）
  - **纯享封面模式**（歌词页点击大封面切换）
- **macOS 原生适配**：
  - 4 套配色一键切换（雅致红白 / 暖纸素白 / 石墨深灰 / 纯粹极黑）
  - 顶部菜单栏快捷控制、键盘媒体键 & AirPods 切歌、控制中心「正在播放」
  - **MacBook Pro Touch Bar** 播放控制与实时单行歌词
  - 快捷键：`Space` 播放/暂停、`⌘ + ← / →` 切歌

---

## 牺牲了什么（以及换来了什么）

为了把体积压到 **~5 MB**、内存压到官方客户端的 **1/5～1/10**，刻意砍掉了：

- **只支持网易云音乐**（不含 QQ 音乐或其他平台）
- **无首页推荐墙 / 榜单 / 评论区 / 动态 / 播客 / MV / 社交**
- **无音乐云盘、无本地音乐管理、无歌单编辑与新建**
- **无桌面顶层悬浮歌词、无音频频谱特效、无内置自动更新**
- **仅支持 macOS（Apple Silicon）**，不跨 Windows / Linux

---

## 编译

需要 macOS (Apple Silicon)、Xcode Command Line Tools 与 Rust：

```bash
chmod +x build.sh
./build.sh /Applications/SilkFM.app
```

---

## 免责声明

仅供学习与个人使用，与网易云音乐无任何官方关联；不存储或分发版权音频，不提供 VIP 破解或版权绕过，请使用本人合法账号登录。遵循 [MIT License](LICENSE)。
