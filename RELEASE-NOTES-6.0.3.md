# SITUserCenter 6.0.3（PHP 8.3）

本版本保留上游 Blessing Skin 6.0.2 的功能集，并完成 PHP 8.3 兼容。

## 变更

- 升级到 Laravel 10，支持 PHP 8.3
- 移除以前单独添加的 SIT 定制功能：
  - 活动创建、报名、签到、活动导出
  - Eduroam 登录
  - OA 登录
  - 实名认证
  - `auth-only` 认证账户
  - Janus 独立 Node 应用
- 恢复上游登录/注册页面，不再注入 SIT 定制按钮
- 保留上游皮肤库、角色、衣柜、举报、管理后台等全部 6.0.2 功能

## 升级

从 6.0.2 升级请阅读：

[UPGRADE-6.0.2-to-6.0.3.md](UPGRADE-6.0.2-to-6.0.3.md)

## 安装包

- `SITUserCenter-6.0.3-php83.zip`
- `SITUserCenter-6.0.3-php83.tar.gz`

包内已包含 `vendor`（no-dev）、`public/app`、`resources/views/assets`，部署时不需要再执行 `composer install` 或前端构建。

## 环境

- PHP 8.3
- MySQL 8 / MariaDB 10.6+
- Nginx，站点根目录指向 `public/`

## 校验

```text
SHA256 (zip):    CD405E2942F222C175F89544679D06C92D4A4158A31C94CF4B3691FC95E5D79E
SHA256 (tar.gz): E679142B37CF050B2DF9FE0B6C3468DC937A68F7E2F0B806CF853E99964EB55B
```
> **2026-12-14 重新打包**：原安装包误带入 `storage/install.lock` 等构建机运行时状态，导致全新部署访问 `/` 或 `/setup` 直接 500。已从包内移除 89 个此类文件（安装标记、编译后的 Twig/Blade 模板、PHPUnit 残留），其余内容未改动，上面两个 SHA256 已同步更新。仓库侧的打包流程修复见 [#1](https://github.com/SIT-Minecraft-Axolotl-Club/SITUserCenter/pull/1)。
