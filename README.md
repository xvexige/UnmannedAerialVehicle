# 无人机 SaaS 平台

> 基于 YOLO 小目标识别优化的智能无人机巡检 SaaS 平台

## 技术栈

| 层次 | 技术 |
|------|------|
| 前端 | Angular 21 + NgRx + Tailwind CSS |
| 后端 | FastAPI + SQLAlchemy 2.0（异步） |
| 数据库 | MySQL 8.0 |
| 缓存/消息 | Redis 7 |
| 对象存储 | MinIO |
| 流媒体 | RTMP + HLS（HLS.js） |
| 容器化 | Docker + Docker Compose |

## 项目结构

```
UnmannedAerialVehicle/
├── UnmannedAerialVehicle-admin/    # FastAPI 后端
│   ├── app/
│   │   ├── api/v1/                 # 所有 REST 路由
│   │   ├── services/               # 业务逻辑层
│   │   ├── models/                 # SQLAlchemy ORM 模型
│   │   ├── schemas/                # Pydantic 请求/响应模型
│   │   ├── core/                   # JWT、权限、异常、中间件
│   │   └── db/                     # 数据库会话、Redis
│   ├── alembic/                    # 数据库迁移
│   ├── requirements.txt
│   ├── .env.example
│   └── Dockerfile
│
├── UnmannedAerialVehicle-web/      # Angular 前端
│   └── src/app/
│       ├── core/                   # 守卫、拦截器、WS服务
│       ├── store/                  # NgRx (auth/alert/drone)
│       ├── layout/                 # 企业工作台 / 运营后台布局
│       └── features/               # 懒加载业务模块
│           ├── auth/               # 登录/注册
│           ├── dashboard/          # 全局驾驶舱大屏
│           ├── monitor/            # 实时监控舱（YOLO视频流）
│           ├── drones/             # 设备管理
│           ├── tasks/              # 任务编排
│           ├── alerts/             # 告警中心
│           ├── reports/            # 报告中心
│           ├── users/              # 组织架构
│           ├── models/             # AI模型对比
│           ├── quota/              # 额度管理
│           ├── plans/              # 套餐商城
│           └── platform/           # 超管后台
│
├── MD/                             # 项目文档
│   ├── database_init.sql           # 数据库初始化脚本
│   ├── 需求文档.md
│   ├── 技术架构设计文档.md
│   ├── 前后端API文档.md
│   └── 前端操作流转逻辑.md
│
├── nginx/nginx.conf                # Nginx 反向代理配置
└── docker-compose.dev.yml          # 开发环境一键启动
```

## 快速启动（Docker Compose）

```bash
# 1. 克隆项目
git clone <repo-url>

# 2. 复制后端环境变量
cp UnmannedAerialVehicle-admin/.env.example UnmannedAerialVehicle-admin/.env

# 3. 一键启动所有服务
docker-compose -f docker-compose.dev.yml up -d

# 服务地址：
# 前端：       http://localhost:4200
# 后端API：    http://localhost:8000
# API文档：    http://localhost:8000/docs
# MinIO控制台：http://localhost:9001
```

## 本地开发

### 后端
```bash
cd UnmannedAerialVehicle-admin
python -m venv .venv
.venv\Scripts\activate          # Windows
pip install -r requirements.txt
cp .env.example .env            # 修改数据库配置
uvicorn app.main:app --reload --port 8000
```

### 前端
```bash
cd UnmannedAerialVehicle-web
npm install
npm start   # 启动在 http://localhost:4200
```

## 默认账号

数据库初始化后，系统内置超级管理员：
- **用户名**：`admin@dronevision.com`
- **密码**：`Admin@123456`（初始化后请立即修改）

## 核心功能

| 优先级 | 功能 | 状态 |
|--------|------|------|
| P0 | 登录/注册、设备管理、任务编排、实时监控舱（YOLO视频流叠加） | ✅ |
| P1 | 全局驾驶舱大屏、告警中心、报告中心 | ✅ |
| P2 | AI模型对比演示、额度管理、历史录像回放 | ✅ |
| P3 | 套餐商城、平台超管后台 | ✅ |

## API 接口文档

启动后端后访问：http://localhost:8000/docs
