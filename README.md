# VLESS-REALITY on Railway (sing-box)

一个最小化的项目，把 **sing-box** 作为 VLESS + Reality 服务端部署到 [Railway](https://railway.com/)，通过 Railway 的 **TCP Proxy** 暴露原始 TCP，从而支持 REALITY 直连。

> 为什么用 sing-box：Xray 的替代里只有 sing-box 原生支持 VLESS-REALITY 服务端（v2ray-core 不支持 Reality）。

## 工作原理

```
客户端  --TLS(Reality)-->  <rand>.proxy.rlwy.net:<port>  (Railway TCP Proxy)  -->  容器内 sing-box :8443
```

Railway 的 HTTP 域名只能走 HTTP，但 Reality 需要原始 TCP。好在 Railway 提供 **TCP Proxy**（Settings → Networking → TCP Proxy），会给你一个公网 `*.proxy.rlwy.net:<端口>` 端点。

## 文件

| 文件 | 作用 |
|------|------|
| `Dockerfile` | alpine 基础镜像，自动下载最新 sing-box 二进制 |
| `entrypoint.sh` | 启动时生成/复用 Reality 凭据、写配置、打印客户端链接、启动 sing-box |
| `railway.json` | Railway 构建与部署配置 |
| `.dockerignore` | 排除无关文件 |

## 部署步骤

### 1. 推到 GitHub
把这个文件夹推到一个 GitHub 仓库（公开或私有均可）。

### 2. 在 Railway 创建项目
- Railway → **New Project** → **Deploy from GitHub repo** → 选你的仓库。
- Railway 检测到 `Dockerfile` 会自动构建。

### 3. 开启 TCP Proxy（关键）
进入 Service → **Settings** → **Networking** → **TCP Proxy** → 填内部端口 `8443`（与 `PORT` 环境变量一致）。
Railway 会生成形如 `morning-haze.proxy.rlwy.net:51234` 的公网端点。

> TCP Proxy 需要 **Hobby 计划**（$5/月 起 + 用量）。Trial 体验金一般也支持测试。

### 4. 拿到客户端分享链接
有两种方式：

**方式 A（推荐，自动）**：在 Service → **Variables** 里新增环境变量
```
SERVER_ADDR=morning-haze.proxy.rlwy.net:51234
```
然后 **Redeploy**。部署日志里会直接打印一行可用的 `vless://...` 链接。

**方式 B（手动）**：从部署日志里复制 `UUID / Public key / Short ID / SNI`，自己拼链接，或用客户端逐项填入。

### 5. 客户端导入
把 `vless://` 链接导入：v2rayN / NekoBox / sing-box / Hiddify / Clash.Meta(mihomo) / Streisand 等。

## 环境变量（全部可选）

| 变量 | 默认 | 说明 |
|------|------|------|
| `PORT` | `8443` | 容器内部监听端口，需与 TCP Proxy 设置一致 |
| `UUID` | 自动生成 | 客户端 UUID（**建议固定**，否则每次重新部署都会变） |
| `PRIVATE_KEY` | 自动生成 | Reality 私钥（**建议固定**） |
| `PUBLIC_KEY` | 自动生成 | 对应公钥。若设置了 `PRIVATE_KEY` 则**必须同时提供** |
| `SHORT_ID` | 自动生成 | Reality shortId（**建议固定**） |
| `SNI` | `www.microsoft.com` | 伪装域名，需支持 TLS1.3 + HTTP/2 |
| `FLOW` | `xtls-rprx-vision` | 流控 |
| `SERVER_ADDR` | 空 | 填 `host:port` 后日志会打印完整分享链接 |
| `LOG_LEVEL` | `warn` | sing-box 日志级别 |
| `NAME` | `railway-reality` | 分享链接的备注名 |

> **固定凭据**：首次部署后从日志拿到 UUID / PRIVATE_KEY / PUBLIC_KEY / SHORT_ID，填回 Variables 里固化，避免重新部署后客户端失效。

## 手动生成凭据（可选）
如果想在本地先生成：
```sh
sing-box generate uuid
sing-box generate reality-keypair
od -An -tx1 -N4 /dev/urandom | tr -d ' '   # shortId
```

## 本地测试
```sh
docker build -t railway-vless-reality .
docker run --rm -p 8443:8443 railway-vless-reality
# 用另一个机器以 vless:// 链接连 host:8443 测试
```

## 备注
- `SNI` 对应的站点（默认 `www.microsoft.com`）必须能从 Railway 出口访问，且支持 TLS1.3 + H2；若被干扰可换成 `www.cloudflare.com`、`www.tesla.com`、`gateway.icloud.com` 等。
- 只做学习/个人自用代理用途，请遵守所在地区法律法规。
