# XiaomiPCManager
小米电脑管家安装 第三方电脑 台式机笔记本

<img width="631" height="113" alt="image" src="https://github.com/user-attachments/assets/f411d231-eda2-4d9e-ab5a-75744fae44e4" />

文件下载放一起，关闭杀毒，点击 运行 一键安装并解锁.bat就行

小米电脑管家 6.0 非小米电脑 一键安装套装
========================================

文件说明：
1. 一键安装并解锁.bat ：双击启动。自动绕过安装机型检查，并在装好后打上 Gosoki 6.0 解锁补丁。
2. XiaomiPCManager_dev_6.0.0.39.exe ：小米官方原版 6.0 安装包。
   日后如果官网发布了更新的 6.0.x 版本，只需把新的 XiaomiPCManager*.exe 放到本目录替换旧安装包即可。
3. tools\ ：辅助工具目录（MiPCM_CLI_v2.0.9.exe + Gosoki unlock.ps1 + setup.ps1）。

注意事项：
- 若 Windows Defender 误报拦截 MiPCM_CLI_v2.0.9.exe 或安装过程中临时释放的 msimg32.dll，
  请打开「Windows 安全中心 -> 保护历史记录」点“允许”并“还原”，然后重新双击 一键安装并解锁.bat 即可。
- 管家自动升级后，如果控制中心字幕转录等按钮失效，重新运行本工具并选 [3] 仅打 Gosoki 补丁即可。
- 互联条件：电脑和小米手机登录同一小米账号、连接同一 Wi-Fi、均开启蓝牙。


需要下载的文件

小米电脑管家 6.0 官方原版安装包

官网入口：https://www.mi.com/service/notebook/drivers （选新款机型，如 TM2430 / TM2429，在应用列表里下载「小米电脑管家」）
这次使用的 6.0.0.39 官方直链： https://cdn.cnbj1.fds.api.mi-img.com/website-storage/P58_P59/APP/XiaomiPCManager/XiaomiPCManager.zip
下载后解压，里面是 XiaomiPCManager_dev_6.0.0.39.exe（以后官网更新的话版本号可能更高，如 6.0.2.x）。

非小米机型安装辅助工具（绕过安装程序机型检查）

项目地址：https://github.com/Higanoneko/MiPCManager_Patch/releases
下载最新版里的 MiPCM_GUI_v*.exe（图形界面，手动操作最方便）或 MiPCM_CLI_v*.exe（命令行版）。

Gosoki 6.0 功能解锁补丁（解锁控制中心字幕转录、AI 降噪等白名单）

项目地址：https://github.com/Gosoki/xiaomi-pcmanager-patch
点击页面上的 Code → Download ZIP 下载并解压。
