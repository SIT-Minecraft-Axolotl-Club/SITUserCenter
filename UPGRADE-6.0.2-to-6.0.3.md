# 从 6.0.2 升级到 6.0.3

**一句话：备份 → 用 6.0.3 的文件覆盖旧目录（保留 `.env` 和 `storage/`）→ 清掉旧缓存 → 打开网站。**

不需要重装、不用改数据库、不用重新配置 Nginx。数据库迁移和版本号切换由程序在升级后的第一次访问时自动完成，通常一两分钟。

---

## 升级到底改了什么

- 框架升级到 Laravel 10，兼容 PHP 8.3（最低 8.1）
- 数据库层面：相对上游 6.0.2 只多一个设置项（`max_texture_width`），**表结构不变**
- 移除了 SIT 定制功能（活动、Eduroam/OA 登录、实名认证、`auth-only` 账户、Janus），见文末附录 A

所以升级动作本质上就是"换代码 + 清缓存"，其它都是常规操作。

## 适用场景

| 你的情况 | 做法 |
|---|---|
| 上游 Blessing Skin 6.0.2 → 6.0.3 | 按下面的标准流程 |
| SIT 定制版 6.0.2 → 6.0.3 | 标准流程 + 附录 A |
| 5.x 或更早版本 | 先升到 6.0.2，再按本文升级 |

环境要求：

- PHP 8.1 及以上（推荐 8.3）
- PHP 扩展：`pdo`、`openssl`、`gd`、`mbstring`、`tokenizer`、`ctype`、`xml`、`json`、`fileinfo`、`zip`、`imagick`
- MySQL 8 / MariaDB 10.6+
- 发布包已经带 `vendor/`、`public/app/`，**不需要** `composer install`，也**不需要**前端构建

下文命令里的变量请换成你的实际值：

```bash
SITE=/www/wwwroot/bs                                             # 站点根目录（有 artisan 的那一层）
WEB_USER=www                                                     # Debian/Ubuntu 一般是 www-data，宝塔/CentOS 一般是 www
PKG=/tmp/SITUserCenter-6.0.3-php83.tar.gz                        # 新版本的包
DB_USER=root; DB_NAME=blessingskin                               # 数据库账号/库名
```

---

## 第 1 步：备份（必须）

```bash
cd "$SITE"
tar -czf /tmp/bs-6.0.2-site.tar.gz .          # 连同 .env、storage、plugins 一起打包
mysqldump -u "$DB_USER" -p "$DB_NAME" > /tmp/bs-6.0.2-db.sql
```

皮肤文件在 `storage/textures/`，可能比较大；磁盘紧张时至少保证 **`.env`、`storage/`、`plugins/` 和数据库** 有备份。

> 没有数据库备份不要往下做。

## 第 2 步：用 6.0.3 的文件覆盖

先把新包解压到临时目录：

```bash
mkdir -p /tmp/bs603
tar -xzf "$PKG" -C /tmp/bs603
# 用 zip 包的话：unzip -o SITUserCenter-6.0.3-php83.zip -d /tmp/bs603
```

再覆盖到站点目录，保留自己的 `.env`、皮肤、插件：

```bash
rsync -a --delete \
  --exclude '.env' \
  --exclude 'storage/' \
  --exclude 'plugins/' \
  --exclude 'public/plugins/' \
  --exclude 'public/lang/' \
  /tmp/bs603/ "$SITE/"
```

没有 `rsync` 就直接解压覆盖，效果一样：

```bash
cd "$SITE"
tar -xzf "$PKG"
```

直接覆盖也能用：包里没有 `.env`，`storage/` 只有 `.gitignore` 占位文件，你的用户数据不会被冲掉。区别只是 6.0.2 里多出来的旧文件会留在原地（一般无害，见"出问题怎么办"）。

## 第 3 步：清掉旧缓存（关键）

```bash
cd "$SITE"
rm -f bootstrap/cache/*.php storage/options.php
rm -rf storage/framework/views/*
```

| 清的是什么 | 不清会怎样 |
|---|---|
| `bootstrap/cache/*.php` | 旧版本的配置/路由/服务缓存，可能加载到 6.0.3 已删除的类，直接 500 |
| `storage/options.php` | 旧版本的站点设置缓存，程序会一直以为还是 6.0.2，每次访问都重新"升级" |
| `storage/framework/views/` | 旧版本编译后的模板 |

## 第 4 步：修权限

```bash
chown -R "$WEB_USER":"$WEB_USER" storage bootstrap/cache plugins public/lang public/plugins
chmod -R ug+rwX storage bootstrap/cache plugins public/lang public/plugins
```

`public/lang`、`public/plugins` 不存在时忽略对应报错即可。

## 第 5 步：打开网站，让它自己升级

浏览器访问站点首页。**第一次访问会自动完成**：

1. `php artisan migrate` —— 补上 6.0.3 的数据库变更
2. 把设置里的版本号写成 `6.0.3`
3. 清空模板缓存
4. 重写 `storage/install.lock`

只要首页正常显示、没有跳转到 `/setup`，升级就完成了。第一次访问可能比平时慢几秒，属正常。

也可以用命令行做同样的事（适合迁移较慢、网页超时的情况）：

```bash
cd "$SITE"
php artisan update
```

---

## 升级后检查（约 1 分钟）

- 首页 200；后台 →「更新」页（`/admin/update`）里显示的当前版本是 6.0.3
- 登录页、注册页 200，能正常登录
- `/skinlib` 正常，皮肤/披风/头像都能显示
- `/admin` 能进
- `storage/logs/laravel.log` 没有新的报错

想确认数据库里的版本号：

```bash
mysql -u "$DB_USER" -p "$DB_NAME" \
  -e "SELECT option_name, option_value FROM 表前缀options WHERE option_name='version';"
# 应为 6.0.3
```

---

## 出问题怎么办

| 现象 | 原因与处理 |
|---|---|
| 全站 500 | 看 `storage/logs/laravel.log`。最常见原因：没删 `bootstrap/cache/*.php`；PHP 版本低于 8.1；缺 `imagick` 扩展 |
| 一直跳 `/setup` 或提示未安装 | 缺 `storage/install.lock`：`touch storage/install.lock` |
| 每次访问都很慢、日志里反复出现升级记录 | 旧站的 `storage/options.php` 没删掉 |
| 某个插件报错、后台打不开 | 旧插件不兼容 Laravel 10：`php artisan plugin:disable 插件名`，再 `php artisan route:clear` |
| 用户登录不了 | `.env` 里的 `APP_KEY` 被改过或重新生成过，恢复旧 `.env`。**不要执行 `key:generate`** |
| 头像/皮肤 404 | `storage/textures/` 没复制过来，或 `storage/` 权限不对 |
| 6.0.2 的旧文件残留要紧吗 | 一般不要紧（不会被路由到）。介意的话用第 2 步的 `rsync --delete` 方式覆盖 |

## 回滚

1. 解压备份覆盖回站点目录：`tar -xzf /tmp/bs-6.0.2-site.tar.gz -C "$SITE"`
2. 恢复数据库：`mysql -u "$DB_USER" -p "$DB_NAME" < /tmp/bs-6.0.2-db.sql`
3. 重载 PHP-FPM / Web 服务器

旧目录和数据库备份确认新版稳定后再删。

---

## 附录 A：从 SIT 定制版 6.0.2 升级

6.0.3 移除了这些 SIT 定制功能：活动（创建/报名/签到/导出）、Eduroam 登录、OA 登录、实名认证、`auth-only` 认证账户、Janus 独立 Node 应用。

- 这些功能留下的数据表/字段可以保留，不影响使用；想清理可以自行 `DROP`
- 只用 OA / Eduroam 登录、没有站内密码的账户，升级后登录不了，需要管理员在后台重置密码，或让用户走"忘记密码"
- Janus 是独立服务，升级后可以停掉
- 旧的 SIT 插件如果不兼容，按上表用 `plugin:disable` 停用

## 附录 B：不动老站，部署到新目录再切换

```bash
mkdir -p /www/wwwroot/bs603
tar -xzf "$PKG" -C /www/wwwroot/bs603

cp -a "$SITE/.env" /www/wwwroot/bs603/
rsync -a "$SITE/storage/" /www/wwwroot/bs603/storage/
rsync -a "$SITE/plugins/" /www/wwwroot/bs603/plugins/
rsync -a "$SITE/public/plugins/" /www/wwwroot/bs603/public/plugins/ 2>/dev/null || true
```

然后按第 3、4 步清理并修权限（路径换成新目录），再把 Nginx/Apache 的站点根目录指到 `/www/wwwroot/bs603/public` 并重载。确认没问题后再删旧目录；出问题把根目录指回去就行。

## 附录 C：可选性能缓存

插件全部确认兼容之后再做（**升级过程中不要开**）：

```bash
php artisan config:cache
php artisan route:cache
php artisan view:cache
```

注意：之后每次启用/停用插件都要重新执行一遍，否则插件路由不生效。

## 附录 D：从源码部署

```bash
composer install --no-dev --optimize-autoloader
```

然后同样执行第 3～5 步。
