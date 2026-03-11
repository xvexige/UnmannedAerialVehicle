# 前后端 API 文档

> **项目**：小目标检测无人机 SaaS 平台
> **版本**：v1.0
> **Base URL**：`https://api.yourdomain.com/v1`
> **数据格式**：请求体与响应体均使用 `application/json`
> **认证方式**：Bearer Token（JWT），在请求头中携带 `Authorization: Bearer <token>`

---

## 统一响应格式

所有接口均遵循以下统一响应结构：

```json
{
  "code": 200,
  "message": "操作成功",
  "data": {}
}
```

| 字段      | 类型    | 说明                                     |
| --------- | ------- | ---------------------------------------- |
| `code`    | integer | 业务状态码，200 表示成功，其余见业务码表 |
| `message` | string  | 提示信息                                 |
| `data`    | object  | 响应数据，无数据时为 `null` 或 `{}`      |

### 业务状态码表

| 业务码 | 说明                   |
| ------ | ---------------------- |
| 200    | 操作成功               |
| 40001  | 参数缺失或格式错误     |
| 40101  | Token 未携带或已过期   |
| 40301  | 无权限访问该资源       |
| 40401  | 资源不存在             |
| 42201  | 数据重复（如重复注册） |
| 50001  | 服务器内部错误         |

### 分页响应结构（列表接口）

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 100,
    "page": 1,
    "size": 10,
    "list": []
  }
}
```

---

## 角色权限说明

| 角色标识           | 说明                   |
| ------------------ | ---------------------- |
| `super_admin`      | 平台超级管理员         |
| `enterprise_admin` | 企业管理员             |
| `pilot`            | 飞手（企业员工）       |
| `analyst`          | 数据分析员（企业员工） |

接口标注 `[权限]` 表示该接口需要对应角色才可访问。

---

## 一、认证模块（Auth）

### 1.1 用户登录

**POST** `/auth/login`

**请求体**：

```json
{
  "username": "admin@example.com",
  "password": "Abc@123456",
  "tenant_code": "ENTERPRISE_001"
}
```

| 参数          | 类型   | 必填 | 说明                                 |
| ------------- | ------ | ---- | ------------------------------------ |
| `username`    | string | 是   | 用户名（邮箱或手机号）               |
| `password`    | string | 是   | 密码（客户端加密后传输）             |
| `tenant_code` | string | 否   | 企业租户编码，超级管理员登录时可不填 |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "登录成功",
  "data": {
    "access_token": "eyJhbGciOiJIUzI1NiIs...",
    "refresh_token": "dGhpcyBpcyBhIHJlZnJlc2g...",
    "expires_in": 7200,
    "user": {
      "id": "u_001",
      "username": "admin@example.com",
      "real_name": "张三",
      "role": "enterprise_admin",
      "tenant_id": "t_001",
      "avatar_url": "https://cdn.example.com/avatar/u_001.jpg"
    }
  }
}
```

**错误响应**（401 Unauthorized）：

```json
{
  "code": 40101,
  "message": "用户名或密码错误",
  "data": null
}
```

---

### 1.2 刷新 Token

**POST** `/auth/refresh`

**请求体**：

```json
{
  "refresh_token": "dGhpcyBpcyBhIHJlZnJlc2g..."
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "刷新成功",
  "data": {
    "access_token": "eyJhbGciOiJIUzI1NiIs...",
    "expires_in": 7200
  }
}
```

---

### 1.3 退出登录

**POST** `/auth/logout`

**请求头**：`Authorization: Bearer <token>`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "退出成功",
  "data": null
}
```

---

### 1.4 修改密码

**PATCH** `/auth/password`

**请求头**：`Authorization: Bearer <token>`

**请求体**：

```json
{
  "old_password": "Abc@123456",
  "new_password": "Xyz@654321"
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "密码修改成功",
  "data": null
}
```

---

## 二、企业管理模块（Tenants）

> 仅 `super_admin` 可访问

### 2.1 获取企业列表

**GET** `/tenants?page=1&size=10&keyword=科技&status=active`

**[权限]**：`super_admin`

**查询参数**：

| 参数      | 类型    | 必填 | 说明                          |
| --------- | ------- | ---- | ----------------------------- |
| `page`    | integer | 否   | 页码，默认 1                  |
| `size`    | integer | 否   | 每页条数，默认 10             |
| `keyword` | string  | 否   | 关键词模糊搜索（企业名称）    |
| `status`  | string  | 否   | 状态筛选：`active` / `frozen` |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 50,
    "page": 1,
    "size": 10,
    "list": [
      {
        "id": "t_001",
        "name": "XX科技有限公司",
        "code": "ENTERPRISE_001",
        "admin_email": "admin@xx-tech.com",
        "user_count": 15,
        "plan": "professional",
        "status": "active",
        "created_at": "2025-01-10T08:00:00Z"
      }
    ]
  }
}
```

---

### 2.2 获取企业详情

**GET** `/tenants/{id}`

**[权限]**：`super_admin`

**路径参数**：`id` — 企业 ID

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "t_001",
    "name": "XX科技有限公司",
    "code": "ENTERPRISE_001",
    "admin_email": "admin@xx-tech.com",
    "phone": "13800138000",
    "address": "北京市海淀区XX路1号",
    "user_count": 15,
    "drone_count": 8,
    "plan": "professional",
    "status": "active",
    "quota": {
      "video_hours_total": 1000,
      "video_hours_used": 320,
      "storage_gb_total": 500,
      "storage_gb_used": 128
    },
    "created_at": "2025-01-10T08:00:00Z",
    "expire_at": "2026-01-10T00:00:00Z"
  }
}
```

---

### 2.3 冻结 / 解冻企业账号

**PATCH** `/tenants/{id}/status`

**[权限]**：`super_admin`

**请求体**：

```json
{
  "status": "frozen",
  "reason": "账单逾期未缴"
}
```

| 参数     | 类型   | 必填 | 说明                |
| -------- | ------ | ---- | ------------------- |
| `status` | string | 是   | `active` / `frozen` |
| `reason` | string | 否   | 操作原因            |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "操作成功",
  "data": null
}
```

---

## 三、用户与组织管理模块（Users）

### 3.1 获取企业用户列表

**GET** `/users?page=1&size=10&role=pilot&keyword=张三`

**[权限]**：`enterprise_admin`

**查询参数**：

| 参数      | 类型    | 必填 | 说明                          |
| --------- | ------- | ---- | ----------------------------- |
| `page`    | integer | 否   | 页码，默认 1                  |
| `size`    | integer | 否   | 每页条数，默认 10             |
| `role`    | string  | 否   | 角色筛选：`pilot` / `analyst` |
| `keyword` | string  | 否   | 关键词搜索（姓名/手机号）     |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 15,
    "page": 1,
    "size": 10,
    "list": [
      {
        "id": "u_002",
        "username": "pilot01@xx-tech.com",
        "real_name": "李四",
        "role": "pilot",
        "phone": "13900139001",
        "status": "active",
        "created_at": "2025-03-01T09:00:00Z"
      }
    ]
  }
}
```

---

### 3.2 创建子账号

**POST** `/users`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "real_name": "李四",
  "phone": "13900139001",
  "email": "lisi@xx-tech.com",
  "role": "pilot",
  "password": "Init@123456"
}
```

| 参数        | 类型   | 必填 | 说明                      |
| ----------- | ------ | ---- | ------------------------- |
| `real_name` | string | 是   | 真实姓名                  |
| `phone`     | string | 是   | 手机号                    |
| `email`     | string | 否   | 邮箱                      |
| `role`      | string | 是   | 角色：`pilot` / `analyst` |
| `password`  | string | 是   | 初始密码                  |

**响应示例**（201 Created）：

```json
{
  "code": 200,
  "message": "账号创建成功",
  "data": {
    "id": "u_003",
    "real_name": "李四",
    "role": "pilot",
    "created_at": "2026-03-10T10:00:00Z"
  }
}
```

---

### 3.3 生成邀请码

**POST** `/users/invite-codes`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "role": "analyst",
  "count": 5,
  "expire_hours": 48
}
```

| 参数           | 类型    | 必填 | 说明                      |
| -------------- | ------- | ---- | ------------------------- |
| `role`         | string  | 是   | 邀请后赋予的角色          |
| `count`        | integer | 否   | 生成数量，默认 1          |
| `expire_hours` | integer | 否   | 有效时长（小时），默认 48 |

**响应示例**（201 Created）：

```json
{
  "code": 200,
  "message": "邀请码生成成功",
  "data": {
    "codes": ["INV-ABCD1", "INV-EFGH2", "INV-IJKL3", "INV-MNOP4", "INV-QRST5"],
    "expire_at": "2026-03-12T10:00:00Z"
  }
}
```

---

### 3.4 获取用户详情

**GET** `/users/{id}`

**[权限]**：`enterprise_admin` 或本人

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "u_002",
    "real_name": "李四",
    "role": "pilot",
    "phone": "13900139001",
    "email": "lisi@xx-tech.com",
    "avatar_url": "https://cdn.example.com/avatar/u_002.jpg",
    "status": "active",
    "last_login_at": "2026-03-09T18:30:00Z",
    "created_at": "2025-03-01T09:00:00Z"
  }
}
```

---

### 3.5 更新用户信息

**PUT** `/users/{id}`

**[权限]**：`enterprise_admin` 或本人（本人只能修改部分字段）

**请求体**：

```json
{
  "real_name": "李四（更新）",
  "phone": "13900139002",
  "email": "lisi_new@xx-tech.com",
  "role": "analyst"
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "更新成功",
  "data": null
}
```

---

### 3.6 删除用户

**DELETE** `/users/{id}`

**[权限]**：`enterprise_admin`

**响应示例**（204 No Content）

---

## 四、无人机设备管理模块（Drones）

### 4.1 获取设备列表

**GET** `/drones?page=1&size=10&status=online&keyword=DJI`

**[权限]**：`enterprise_admin` / `pilot` / `analyst`

**查询参数**：

| 参数      | 类型    | 必填 | 说明                                   |
| --------- | ------- | ---- | -------------------------------------- |
| `page`    | integer | 否   | 页码，默认 1                           |
| `size`    | integer | 否   | 每页条数，默认 10                      |
| `status`  | string  | 否   | 状态：`online` / `offline` / `in_task` |
| `keyword` | string  | 否   | 关键词（设备名称 / SN 码）             |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 8,
    "page": 1,
    "size": 10,
    "list": [
      {
        "id": "d_001",
        "name": "巡检无人机-01",
        "sn": "DJI20250101001",
        "model": "DJI Matrice 300 RTK",
        "status": "online",
        "battery_level": 85,
        "location": {
          "longitude": 116.3912,
          "latitude": 39.9073,
          "altitude": 120.5
        },
        "compute_mode": "cloud",
        "last_heartbeat_at": "2026-03-10T10:01:00Z"
      }
    ]
  }
}
```

---

### 4.2 绑定无人机

**POST** `/drones`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "name": "巡检无人机-02",
  "sn": "DJI20250101002",
  "model": "DJI Matrice 300 RTK",
  "secret_key": "DRONE_SECRET_XXXXXX",
  "compute_mode": "edge"
}
```

| 参数           | 类型   | 必填 | 说明                                     |
| -------------- | ------ | ---- | ---------------------------------------- |
| `name`         | string | 是   | 设备名称                                 |
| `sn`           | string | 是   | 设备 SN 码                               |
| `model`        | string | 否   | 设备型号                                 |
| `secret_key`   | string | 是   | 设备绑定密钥                             |
| `compute_mode` | string | 否   | 计算模式：`cloud` / `edge`，默认 `cloud` |

**响应示例**（201 Created）：

```json
{
  "code": 200,
  "message": "绑定成功",
  "data": {
    "id": "d_002",
    "name": "巡检无人机-02",
    "sn": "DJI20250101002",
    "status": "offline",
    "created_at": "2026-03-10T10:05:00Z"
  }
}
```

---

### 4.3 获取设备详情

**GET** `/drones/{id}`

**[权限]**：`enterprise_admin` / `pilot` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "d_001",
    "name": "巡检无人机-01",
    "sn": "DJI20250101001",
    "model": "DJI Matrice 300 RTK",
    "status": "in_task",
    "battery_level": 72,
    "location": {
      "longitude": 116.3912,
      "latitude": 39.9073,
      "altitude": 120.5
    },
    "compute_mode": "cloud",
    "edge_node_id": null,
    "current_task_id": "task_008",
    "stream_url": "rtmp://stream.example.com/live/d_001",
    "last_heartbeat_at": "2026-03-10T10:01:00Z",
    "created_at": "2025-01-15T08:00:00Z"
  }
}
```

---

### 4.4 更新设备信息

**PATCH** `/drones/{id}`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "name": "巡检无人机-01（城东区）",
  "compute_mode": "edge",
  "edge_node_id": "node_002"
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "更新成功",
  "data": null
}
```

---

### 4.5 解绑无人机

**DELETE** `/drones/{id}`

**[权限]**：`enterprise_admin`

**响应示例**（204 No Content）

---

### 4.6 获取设备实时遥测数据

**GET** `/drones/{id}/telemetry`

**[权限]**：`enterprise_admin` / `pilot` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "drone_id": "d_001",
    "battery_level": 72,
    "speed_ms": 8.5,
    "altitude": 120.5,
    "location": {
      "longitude": 116.3912,
      "latitude": 39.9073
    },
    "signal_strength": -65,
    "temperature_celsius": 28,
    "timestamp": "2026-03-10T10:01:30Z"
  }
}
```

---

## 五、任务管理模块（Tasks）

### 5.1 获取任务列表

**GET** `/tasks?page=1&size=10&status=in_progress&assignee_id=u_002`

**[权限]**：`enterprise_admin`（全部） / `pilot` / `analyst`（仅自己的任务）

**查询参数**：

| 参数          | 类型    | 必填 | 说明                                                        |
| ------------- | ------- | ---- | ----------------------------------------------------------- |
| `page`        | integer | 否   | 页码，默认 1                                                |
| `size`        | integer | 否   | 每页条数，默认 10                                           |
| `status`      | string  | 否   | 状态：`pending` / `in_progress` / `completed` / `cancelled` |
| `assignee_id` | string  | 否   | 指派人 ID 筛选                                              |
| `drone_id`    | string  | 否   | 无人机 ID 筛选                                              |
| `date`        | string  | 否   | 日期筛选，格式 `YYYY-MM-DD`                                 |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 30,
    "page": 1,
    "size": 10,
    "list": [
      {
        "id": "task_008",
        "name": "城东区早高峰巡检",
        "status": "in_progress",
        "drone_id": "d_001",
        "drone_name": "巡检无人机-01",
        "assignee_id": "u_002",
        "assignee_name": "李四",
        "scheduled_at": "2026-03-10T07:00:00Z",
        "started_at": "2026-03-10T07:05:00Z",
        "completed_at": null,
        "created_at": "2026-03-09T18:00:00Z"
      }
    ]
  }
}
```

---

### 5.2 创建任务

**POST** `/tasks`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "name": "城东区早高峰巡检",
  "description": "负责城东区主干道早高峰交通监测",
  "drone_id": "d_001",
  "assignee_id": "u_002",
  "scheduled_at": "2026-03-10T07:00:00Z",
  "waypoints": [
    { "longitude": 116.3912, "latitude": 39.9073, "altitude": 120 },
    { "longitude": 116.3950, "latitude": 39.9100, "altitude": 120 }
  ],
  "model_id": "model_003"
}
```

| 参数           | 类型   | 必填 | 说明                     |
| -------------- | ------ | ---- | ------------------------ |
| `name`         | string | 是   | 任务名称                 |
| `description`  | string | 否   | 任务描述                 |
| `drone_id`     | string | 是   | 关联的无人机 ID          |
| `assignee_id`  | string | 是   | 指派的员工 ID            |
| `scheduled_at` | string | 是   | 计划开始时间（ISO 8601） |
| `waypoints`    | array  | 否   | 航点列表                 |
| `model_id`     | string | 否   | 指定使用的 AI 模型 ID    |

**响应示例**（201 Created）：

```json
{
  "code": 200,
  "message": "任务创建成功",
  "data": {
    "id": "task_009",
    "name": "城东区早高峰巡检",
    "status": "pending",
    "created_at": "2026-03-09T20:00:00Z"
  }
}
```

---

### 5.3 获取任务详情

**GET** `/tasks/{id}`

**[权限]**：`enterprise_admin` / 任务负责人

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "task_008",
    "name": "城东区早高峰巡检",
    "description": "负责城东区主干道早高峰交通监测",
    "status": "in_progress",
    "drone_id": "d_001",
    "drone_name": "巡检无人机-01",
    "assignee_id": "u_002",
    "assignee_name": "李四",
    "model_id": "model_003",
    "model_name": "小目标增强-v2.1",
    "scheduled_at": "2026-03-10T07:00:00Z",
    "started_at": "2026-03-10T07:05:00Z",
    "completed_at": null,
    "waypoints": [
      { "longitude": 116.3912, "latitude": 39.9073, "altitude": 120 }
    ],
    "statistics": {
      "vehicle_count": 412,
      "pedestrian_count": 87,
      "alert_count": 3
    },
    "created_at": "2026-03-09T18:00:00Z"
  }
}
```

---

### 5.4 更新任务状态

**PATCH** `/tasks/{id}/status`

**[权限]**：`enterprise_admin` / 任务负责人

**请求体**：

```json
{
  "status": "completed",
  "remark": "任务正常完成，共飞行45分钟"
}
```

| 参数     | 类型   | 必填 | 说明                                                  |
| -------- | ------ | ---- | ----------------------------------------------------- |
| `status` | string | 是   | `pending` / `in_progress` / `completed` / `cancelled` |
| `remark` | string | 否   | 备注                                                  |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "状态更新成功",
  "data": null
}
```

---

### 5.5 删除任务

**DELETE** `/tasks/{id}`

**[权限]**：`enterprise_admin`（仅可删除 `pending` 状态任务）

**响应示例**（204 No Content）

---

## 六、实时监控模块（Monitor）

### 6.1 获取全局地图无人机实时位置

**GET** `/monitor/map`

**[权限]**：`enterprise_admin` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "drones": [
      {
        "drone_id": "d_001",
        "drone_name": "巡检无人机-01",
        "status": "in_task",
        "task_id": "task_008",
        "location": {
          "longitude": 116.3912,
          "latitude": 39.9073,
          "altitude": 120.5
        },
        "battery_level": 72
      }
    ],
    "timestamp": "2026-03-10T10:05:00Z"
  }
}
```

---

### 6.2 获取单机监控舱数据

**GET** `/monitor/drones/{drone_id}`

**[权限]**：`enterprise_admin` / `pilot` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "drone_id": "d_001",
    "drone_name": "巡检无人机-01",
    "stream_url": "rtmp://stream.example.com/live/d_001",
    "stream_ws_url": "wss://stream.example.com/ws/d_001",
    "current_task": {
      "id": "task_008",
      "name": "城东区早高峰巡检"
    },
    "realtime_stats": {
      "vehicle_count_current": 53,
      "pedestrian_count_current": 12,
      "congestion_index": 0.73,
      "detection_fps": 25
    },
    "telemetry": {
      "battery_level": 72,
      "altitude": 120.5,
      "speed_ms": 8.5,
      "location": {
        "longitude": 116.3912,
        "latitude": 39.9073
      }
    }
  }
}
```

---

### 6.3 导出当前画面结构化报告

**POST** `/monitor/drones/{drone_id}/snapshot-report`

**[权限]**：`enterprise_admin` / `pilot` / `analyst`

**请求体**：

```json
{
  "format": "pdf",
  "include_screenshot": true
}
```

| 参数                 | 类型    | 必填 | 说明                                  |
| -------------------- | ------- | ---- | ------------------------------------- |
| `format`             | string  | 否   | 导出格式：`pdf` / `excel`，默认 `pdf` |
| `include_screenshot` | boolean | 否   | 是否包含截图，默认 `true`             |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "报告生成成功",
  "data": {
    "report_id": "rpt_snap_001",
    "download_url": "https://cdn.example.com/reports/rpt_snap_001.pdf",
    "expires_at": "2026-03-10T12:00:00Z"
  }
}
```

---

## 七、告警管理模块（Alerts）

### 7.1 获取告警列表

**GET** `/alerts?page=1&size=20&type=congestion&status=unread`

**[权限]**：`enterprise_admin` / `analyst`

**查询参数**：

| 参数       | 类型    | 必填 | 说明                                                         |
| ---------- | ------- | ---- | ------------------------------------------------------------ |
| `page`     | integer | 否   | 页码，默认 1                                                 |
| `size`     | integer | 否   | 每页条数，默认 20                                            |
| `type`     | string  | 否   | 告警类型：`illegal_parking` / `congestion` / `intrusion` / `other` |
| `status`   | string  | 否   | 状态：`unread` / `read` / `resolved`                         |
| `drone_id` | string  | 否   | 无人机 ID 筛选                                               |
| `date`     | string  | 否   | 日期筛选，格式 `YYYY-MM-DD`                                  |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 12,
    "page": 1,
    "size": 20,
    "list": [
      {
        "id": "alert_001",
        "type": "illegal_parking",
        "description": "车牌 京A·12345 在禁停区停留超过3分钟",
        "level": "warning",
        "status": "unread",
        "drone_id": "d_001",
        "drone_name": "巡检无人机-01",
        "task_id": "task_008",
        "location": {
          "longitude": 116.3912,
          "latitude": 39.9073
        },
        "snapshot_url": "https://cdn.example.com/snapshots/alert_001.jpg",
        "triggered_at": "2026-03-10T08:23:00Z"
      }
    ]
  }
}
```

---

### 7.2 获取告警详情

**GET** `/alerts/{id}`

**[权限]**：`enterprise_admin` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "alert_001",
    "type": "illegal_parking",
    "description": "车牌 京A·12345 在禁停区停留超过3分钟",
    "level": "warning",
    "status": "unread",
    "drone_id": "d_001",
    "task_id": "task_008",
    "location": {
      "longitude": 116.3912,
      "latitude": 39.9073
    },
    "snapshot_url": "https://cdn.example.com/snapshots/alert_001.jpg",
    "video_clip_url": "https://cdn.example.com/clips/alert_001.mp4",
    "detection_data": {
      "object_type": "car",
      "confidence": 0.97,
      "bounding_box": { "x": 120, "y": 80, "width": 60, "height": 40 }
    },
    "triggered_at": "2026-03-10T08:23:00Z"
  }
}
```

---

### 7.3 更新告警状态（标记已读 / 处理）

**PATCH** `/alerts/{id}/status`

**[权限]**：`enterprise_admin` / `analyst`

**请求体**：

```json
{
  "status": "resolved",
  "remark": "已通知交警处理"
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "更新成功",
  "data": null
}
```

---

### 7.4 批量标记告警已读

**PATCH** `/alerts/batch-read`

**[权限]**：`enterprise_admin` / `analyst`

**请求体**：

```json
{
  "ids": ["alert_001", "alert_002", "alert_003"]
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "批量标记成功",
  "data": { "updated_count": 3 }
}
```

---

## 八、历史数据与报告模块（Reports）

### 8.1 获取任务报告列表

**GET** `/reports?page=1&size=10&task_id=task_008&start_date=2026-03-01&end_date=2026-03-10`

**[权限]**：`enterprise_admin` / `analyst`

**查询参数**：

| 参数         | 类型    | 必填 | 说明                  |
| ------------ | ------- | ---- | --------------------- |
| `page`       | integer | 否   | 页码，默认 1          |
| `size`       | integer | 否   | 每页条数，默认 10     |
| `task_id`    | string  | 否   | 关联任务 ID           |
| `drone_id`   | string  | 否   | 无人机 ID             |
| `start_date` | string  | 否   | 开始日期 `YYYY-MM-DD` |
| `end_date`   | string  | 否   | 结束日期 `YYYY-MM-DD` |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 25,
    "page": 1,
    "size": 10,
    "list": [
      {
        "id": "rpt_001",
        "task_id": "task_008",
        "task_name": "城东区早高峰巡检",
        "drone_id": "d_001",
        "drone_name": "巡检无人机-01",
        "vehicle_count": 412,
        "pedestrian_count": 87,
        "alert_count": 3,
        "flight_duration_min": 45,
        "created_at": "2026-03-10T09:00:00Z"
      }
    ]
  }
}
```

---

### 8.2 获取报告详情

**GET** `/reports/{id}`

**[权限]**：`enterprise_admin` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "rpt_001",
    "task_id": "task_008",
    "task_name": "城东区早高峰巡检",
    "drone_id": "d_001",
    "flight_duration_min": 45,
    "flight_distance_km": 12.3,
    "statistics": {
      "vehicle_count": 412,
      "pedestrian_count": 87,
      "alert_count": 3,
      "peak_congestion_index": 0.91
    },
    "timeline": [
      { "time": "07:05", "vehicle_count": 45, "congestion_index": 0.30 },
      { "time": "07:30", "vehicle_count": 89, "congestion_index": 0.75 }
    ],
    "key_snapshots": [
      {
        "snapshot_url": "https://cdn.example.com/snapshots/rpt_001_01.jpg",
        "description": "检测到违停车辆",
        "captured_at": "2026-03-10T08:23:00Z"
      }
    ],
    "trajectory": [
      { "longitude": 116.3912, "latitude": 39.9073, "timestamp": "2026-03-10T07:05:00Z" }
    ],
    "created_at": "2026-03-10T09:00:00Z"
  }
}
```

---

### 8.3 导出报告

**POST** `/reports/{id}/export`

**[权限]**：`enterprise_admin` / `analyst`

**请求体**：

```json
{
  "format": "pdf",
  "include_trajectory": true,
  "include_snapshots": true
}
```

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "导出成功",
  "data": {
    "download_url": "https://cdn.example.com/reports/rpt_001.pdf",
    "expires_at": "2026-03-11T09:00:00Z"
  }
}
```

---

### 8.4 历史视频录像查询

**GET** `/reports/{id}/recordings?start_time=07:00&end_time=08:00`

**[权限]**：`enterprise_admin` / `analyst`

**查询参数**：

| 参数         | 类型   | 必填 | 说明             |
| ------------ | ------ | ---- | ---------------- |
| `start_time` | string | 否   | 起始时间 `HH:MM` |
| `end_time`   | string | 否   | 结束时间 `HH:MM` |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "recordings": [
      {
        "id": "rec_001",
        "start_at": "2026-03-10T07:00:00Z",
        "end_at": "2026-03-10T08:00:00Z",
        "duration_min": 60,
        "play_url": "https://vod.example.com/rec_001/index.m3u8",
        "size_mb": 1024
      }
    ]
  }
}
```

---

## 九、AI 算法模型管理模块（Models）

### 9.1 获取模型列表

**GET** `/models?page=1&size=10&scene=highway`

**[权限]**：`enterprise_admin` / `analyst` / `super_admin`

**查询参数**：

| 参数    | 类型    | 必填 | 说明                                                         |
| ------- | ------- | ---- | ------------------------------------------------------------ |
| `page`  | integer | 否   | 页码，默认 1                                                 |
| `scene` | string  | 否   | 场景筛选：`highway` / `intersection` / `night` / `bad_weather` |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 5,
    "page": 1,
    "size": 10,
    "list": [
      {
        "id": "model_003",
        "name": "小目标增强-v2.1",
        "version": "2.1.0",
        "scene": "highway",
        "description": "针对高空高速公路场景优化，小目标漏检率降低62%",
        "map50": 0.921,
        "fps": 28,
        "is_default": false,
        "published_at": "2025-12-01T00:00:00Z"
      },
      {
        "id": "model_001",
        "name": "YOLOv8-原生",
        "version": "8.0.0",
        "scene": "general",
        "description": "标准 YOLOv8 基线模型",
        "map50": 0.743,
        "fps": 35,
        "is_default": true,
        "published_at": "2024-06-01T00:00:00Z"
      }
    ]
  }
}
```

---

### 9.2 获取模型详情

**GET** `/models/{id}`

**[权限]**：`enterprise_admin` / `analyst` / `super_admin`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "id": "model_003",
    "name": "小目标增强-v2.1",
    "version": "2.1.0",
    "scene": "highway",
    "description": "针对高空高速公路场景优化，小目标漏检率降低62%",
    "metrics": {
      "map50": 0.921,
      "map75": 0.867,
      "recall": 0.935,
      "precision": 0.912,
      "fps": 28,
      "miss_rate": 0.065
    },
    "comparison": {
      "baseline_model_id": "model_001",
      "miss_rate_improvement": "62%",
      "false_positive_reduction": "41%"
    },
    "size_mb": 45.2,
    "published_at": "2025-12-01T00:00:00Z"
  }
}
```

---

### 9.3 模型效果对比（Demo）

**POST** `/models/compare`

**[权限]**：`enterprise_admin` / `analyst` / `super_admin`

**请求体**：

```json
{
  "model_a_id": "model_001",
  "model_b_id": "model_003",
  "video_url": "https://cdn.example.com/demo/highway_sample.mp4"
}
```

| 参数         | 类型   | 必填 | 说明                                 |
| ------------ | ------ | ---- | ------------------------------------ |
| `model_a_id` | string | 是   | 对比模型 A 的 ID                     |
| `model_b_id` | string | 是   | 对比模型 B 的 ID                     |
| `video_url`  | string | 否   | 自定义测试视频，不填则用默认演示视频 |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "对比任务已创建",
  "data": {
    "compare_job_id": "cmp_001",
    "status": "processing",
    "estimated_seconds": 30,
    "poll_url": "/models/compare/cmp_001/result"
  }
}
```

---

### 9.4 获取模型对比结果

**GET** `/models/compare/{compare_job_id}/result`

**[权限]**：`enterprise_admin` / `analyst` / `super_admin`

**路径参数**：`compare_job_id` — 对比任务 ID

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "compare_job_id": "cmp_001",
    "status": "completed",
    "model_a": {
      "id": "model_001",
      "name": "YOLOv8-原生",
      "map50": 0.743,
      "miss_rate": 0.257,
      "fps": 35,
      "result_video_url": "https://cdn.example.com/compare/cmp_001_a.mp4"
    },
    "model_b": {
      "id": "model_003",
      "name": "小目标增强-v2.1",
      "map50": 0.921,
      "miss_rate": 0.065,
      "fps": 28,
      "result_video_url": "https://cdn.example.com/compare/cmp_001_b.mp4"
    },
    "summary": {
      "miss_rate_improvement": "74.7%",
      "map50_improvement": "23.9%"
    },
    "completed_at": "2026-03-10T10:30:00Z"
  }
}
```

---

### 9.5 发布 / 上架新模型

**POST** `/models`

**[权限]**：`super_admin`

**请求体**：

```json
{
  "name": "小目标增强-v2.2",
  "version": "2.2.0",
  "scene": "night",
  "description": "夜间红外识别增强版",
  "file_url": "https://oss.example.com/models/yolo_enhanced_v2.2.pt",
  "metrics": {
    "map50": 0.935,
    "map75": 0.881,
    "recall": 0.948,
    "precision": 0.924,
    "fps": 26,
    "miss_rate": 0.052
  }
}
```

| 参数          | 类型   | 必填 | 说明                                              |
| ------------- | ------ | ---- | ------------------------------------------------- |
| `name`        | string | 是   | 模型名称                                          |
| `version`     | string | 是   | 版本号                                            |
| `scene`       | string | 是   | 适用场景：`highway` / `intersection` / `night` / `bad_weather` / `general` |
| `description` | string | 否   | 模型描述                                          |
| `file_url`    | string | 是   | 模型权重文件地址                                  |
| `metrics`     | object | 否   | 性能指标                                          |

**响应示例**（201 Created）：

```json
{
  "code": 200,
  "message": "模型发布成功",
  "data": {
    "id": "model_005",
    "name": "小目标增强-v2.2",
    "published_at": "2026-03-10T11:00:00Z"
  }
}
```

---

### 9.6 删除模型

**DELETE** `/models/{id}`

**[权限]**：`super_admin`

**响应示例**（204 No Content）

---

## 十、数据大屏与统计模块（Dashboard）

### 10.1 获取企业端今日统计概览

**GET** `/dashboard/overview`

**[权限]**：`enterprise_admin` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "date": "2026-03-10",
    "total_flights": 12,
    "active_drones": 3,
    "total_vehicle_count": 5842,
    "total_pedestrian_count": 1230,
    "total_alert_count": 18,
    "resolved_alert_count": 14,
    "total_flight_hours": 8.5
  }
}
```

---

### 10.2 获取交通流量趋势（折线图数据）

**GET** `/dashboard/traffic-trend?date=2026-03-10&drone_id=d_001&interval=30`

**[权限]**：`enterprise_admin` / `analyst`

**查询参数**：

| 参数       | 类型    | 必填 | 说明                             |
| ---------- | ------- | ---- | -------------------------------- |
| `date`     | string  | 否   | 日期，默认今天，格式 `YYYY-MM-DD` |
| `drone_id` | string  | 否   | 无人机 ID，不填则汇总全部        |
| `interval` | integer | 否   | 时间粒度（分钟），默认 30        |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "date": "2026-03-10",
    "interval_minutes": 30,
    "series": [
      { "time": "06:00", "vehicle_count": 120, "pedestrian_count": 30, "congestion_index": 0.21 },
      { "time": "06:30", "vehicle_count": 280, "pedestrian_count": 65, "congestion_index": 0.45 },
      { "time": "07:00", "vehicle_count": 560, "pedestrian_count": 102, "congestion_index": 0.78 },
      { "time": "07:30", "vehicle_count": 698, "pedestrian_count": 134, "congestion_index": 0.91 },
      { "time": "08:00", "vehicle_count": 542, "pedestrian_count": 118, "congestion_index": 0.72 }
    ]
  }
}
```

---

### 10.3 获取告警类型分布（饼图数据）

**GET** `/dashboard/alert-distribution?date=2026-03-10`

**[权限]**：`enterprise_admin` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "date": "2026-03-10",
    "total": 18,
    "distribution": [
      { "type": "illegal_parking", "label": "违停告警", "count": 9, "percentage": 50.0 },
      { "type": "congestion",      "label": "拥堵告警", "count": 6, "percentage": 33.3 },
      { "type": "intrusion",       "label": "入侵告警", "count": 2, "percentage": 11.1 },
      { "type": "other",           "label": "其他",     "count": 1, "percentage": 5.6  }
    ]
  }
}
```

---

### 10.4 获取近 7 天飞行架次趋势

**GET** `/dashboard/flight-trend`

**[权限]**：`enterprise_admin` / `analyst`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "series": [
      { "date": "2026-03-04", "flight_count": 8,  "flight_hours": 6.2 },
      { "date": "2026-03-05", "flight_count": 10, "flight_hours": 7.5 },
      { "date": "2026-03-06", "flight_count": 9,  "flight_hours": 6.8 },
      { "date": "2026-03-07", "flight_count": 11, "flight_hours": 8.1 },
      { "date": "2026-03-08", "flight_count": 7,  "flight_hours": 5.3 },
      { "date": "2026-03-09", "flight_count": 13, "flight_hours": 9.2 },
      { "date": "2026-03-10", "flight_count": 12, "flight_hours": 8.5 }
    ]
  }
}
```

---

## 十一、服务套餐与商城模块（Plans）

### 11.1 获取套餐列表

**GET** `/plans`

**[权限]**：`enterprise_admin` / `super_admin`（所有人可查看可用套餐）

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "list": [
      {
        "id": "plan_basic",
        "name": "基础版",
        "price_monthly": 2999,
        "features": {
          "max_drones": 5,
          "video_hours_monthly": 200,
          "storage_gb": 100,
          "night_detection": false,
          "edge_computing": false,
          "support_level": "工单支持"
        },
        "description": "适合小规模巡检，仅支持白天识别"
      },
      {
        "id": "plan_professional",
        "name": "专业版",
        "price_monthly": 8999,
        "features": {
          "max_drones": 20,
          "video_hours_monthly": 1000,
          "storage_gb": 500,
          "night_detection": true,
          "edge_computing": true,
          "support_level": "专属客服"
        },
        "description": "支持夜间红外识别、边缘推理，适合中大型企业"
      },
      {
        "id": "plan_enterprise",
        "name": "旗舰版",
        "price_monthly": 0,
        "features": {
          "max_drones": -1,
          "video_hours_monthly": -1,
          "storage_gb": -1,
          "night_detection": true,
          "edge_computing": true,
          "support_level": "一对一驻场"
        },
        "description": "无限额度，私有化部署，联系商务定制"
      }
    ]
  }
}
```

---

### 11.2 购买 / 升级套餐

**POST** `/plans/subscribe`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "plan_id": "plan_professional",
  "duration_months": 12,
  "payment_method": "alipay"
}
```

| 参数             | 类型    | 必填 | 说明                                       |
| ---------------- | ------- | ---- | ------------------------------------------ |
| `plan_id`        | string  | 是   | 套餐 ID                                    |
| `duration_months`| integer | 是   | 购买时长（月），可选 1 / 6 / 12            |
| `payment_method` | string  | 是   | 支付方式：`alipay` / `wechat` / `transfer` |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "订单创建成功，请完成支付",
  "data": {
    "order_id": "ord_20260310001",
    "plan_name": "专业版",
    "amount": 107988,
    "currency": "CNY",
    "pay_url": "https://pay.example.com/checkout/ord_20260310001",
    "expires_at": "2026-03-10T10:45:00Z"
  }
}
```

---

### 11.3 获取当前企业订阅信息

**GET** `/plans/current`

**[权限]**：`enterprise_admin`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "plan_id": "plan_professional",
    "plan_name": "专业版",
    "status": "active",
    "started_at": "2025-03-10T00:00:00Z",
    "expire_at": "2026-03-10T00:00:00Z",
    "auto_renew": true,
    "features": {
      "max_drones": 20,
      "night_detection": true,
      "edge_computing": true
    }
  }
}
```

---

## 十二、计费与额度管理模块（Quota）

### 12.1 获取当前企业额度使用情况

**GET** `/quota`

**[权限]**：`enterprise_admin`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "tenant_id": "t_001",
    "billing_cycle": "2026-02-10 ~ 2026-03-10",
    "video_hours": {
      "total": 1000,
      "used": 368,
      "remaining": 632,
      "usage_percent": 36.8
    },
    "storage_gb": {
      "total": 500,
      "used": 152,
      "remaining": 348,
      "usage_percent": 30.4
    },
    "api_calls": {
      "total": 500000,
      "used": 123456,
      "remaining": 376544,
      "usage_percent": 24.7
    },
    "alert_threshold_percent": 80,
    "is_near_limit": false
  }
}
```

---

### 12.2 更新额度预警阈值

**PATCH** `/quota/alert-threshold`

**[权限]**：`enterprise_admin`

**请求体**：

```json
{
  "alert_threshold_percent": 80
}
```

| 参数                       | 类型    | 必填 | 说明                           |
| -------------------------- | ------- | ---- | ------------------------------ |
| `alert_threshold_percent`  | integer | 是   | 预警阈值（百分比），范围 50~95 |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "预警阈值更新成功",
  "data": null
}
```

---

### 12.3 获取额度消耗明细

**GET** `/quota/usage-logs?page=1&size=20&type=video_hours&start_date=2026-03-01`

**[权限]**：`enterprise_admin`

**查询参数**：

| 参数         | 类型    | 必填 | 说明                                          |
| ------------ | ------- | ---- | --------------------------------------------- |
| `page`       | integer | 否   | 页码，默认 1                                  |
| `size`       | integer | 否   | 每页条数，默认 20                             |
| `type`       | string  | 否   | 类型：`video_hours` / `storage_gb` / `api_calls` |
| `start_date` | string  | 否   | 开始日期 `YYYY-MM-DD`                         |
| `end_date`   | string  | 否   | 结束日期 `YYYY-MM-DD`                         |

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "total": 45,
    "page": 1,
    "size": 20,
    "list": [
      {
        "id": "log_001",
        "type": "video_hours",
        "amount": 1.5,
        "description": "任务 task_008 视频解析消耗",
        "task_id": "task_008",
        "drone_id": "d_001",
        "created_at": "2026-03-10T09:00:00Z"
      }
    ]
  }
}
```

---

## 十三、平台全局数据驾驶舱（Platform Dashboard）

> 仅 `super_admin` 可访问

### 13.1 获取平台宏观统计数据

**GET** `/platform/dashboard`

**[权限]**：`super_admin`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "timestamp": "2026-03-10T10:05:00Z",
    "tenants": {
      "total": 58,
      "active": 53,
      "frozen": 5,
      "new_this_month": 4
    },
    "streams": {
      "concurrent_count": 24,
      "max_capacity": 100
    },
    "compute": {
      "gpu_usage_percent": 67.3,
      "cpu_usage_percent": 45.8,
      "memory_usage_percent": 58.2
    },
    "api_calls_today": 872341,
    "total_drones_online": 24,
    "total_alerts_today": 213
  }
}
```

---

### 13.2 获取平台近 30 天租户增长趋势

**GET** `/platform/tenant-growth`

**[权限]**：`super_admin`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "series": [
      { "date": "2026-02-09", "new_count": 2, "total_count": 54 },
      { "date": "2026-02-10", "new_count": 0, "total_count": 54 },
      { "date": "2026-03-10", "new_count": 1, "total_count": 58 }
    ]
  }
}
```

---

### 13.3 获取服务器算力监控

**GET** `/platform/compute-monitor`

**[权限]**：`super_admin`

**响应示例**（200 OK）：

```json
{
  "code": 200,
  "message": "查询成功",
  "data": {
    "nodes": [
      {
        "node_id": "gpu_node_01",
        "name": "GPU推理节点-01",
        "type": "cloud",
        "gpu_model": "NVIDIA A100",
        "gpu_usage_percent": 72.5,
        "memory_used_gb": 36.4,
        "memory_total_gb": 80,
        "active_streams": 10,
        "status": "healthy"
      },
      {
        "node_id": "edge_node_01",
        "name": "边缘计算节点-01",
        "type": "edge",
        "gpu_model": "NVIDIA Jetson Orin",
        "gpu_usage_percent": 48.3,
        "memory_used_gb": 6.1,
        "memory_total_gb": 16,
        "active_streams": 2,
        "status": "healthy"
      }
    ]
  }
}
```

---

## 十四、WebSocket 实时推送说明

系统提供以下 WebSocket 通道，用于前端接收实时数据推送，无需轮询。

**连接地址**：`wss://api.yourdomain.com/v1/ws`

**鉴权方式**：连接时在 URL 中携带 token，如：
`wss://api.yourdomain.com/v1/ws?token=<access_token>`

---

### 14.1 无人机实时遥测推送

**订阅消息（客户端发送）**：

```json
{
  "action": "subscribe",
  "channel": "drone_telemetry",
  "drone_id": "d_001"
}
```

**服务端推送（每秒一次）**：

```json
{
  "channel": "drone_telemetry",
  "drone_id": "d_001",
  "data": {
    "battery_level": 71,
    "altitude": 121.2,
    "speed_ms": 8.8,
    "location": {
      "longitude": 116.3915,
      "latitude": 39.9075
    },
    "signal_strength": -66,
    "timestamp": "2026-03-10T10:01:31Z"
  }
}
```

---

### 14.2 AI 识别结果实时推送

**订阅消息（客户端发送）**：

```json
{
  "action": "subscribe",
  "channel": "detection_result",
  "drone_id": "d_001"
}
```

**服务端推送（每帧检测完成后推送）**：

```json
{
  "channel": "detection_result",
  "drone_id": "d_001",
  "data": {
    "frame_id": 12045,
    "timestamp": "2026-03-10T10:01:31Z",
    "detections": [
      {
        "object_type": "car",
        "confidence": 0.96,
        "bounding_box": { "x": 210, "y": 150, "width": 55, "height": 35 }
      },
      {
        "object_type": "pedestrian",
        "confidence": 0.88,
        "bounding_box": { "x": 320, "y": 200, "width": 20, "height": 45 }
      }
    ],
    "vehicle_count": 48,
    "pedestrian_count": 11,
    "congestion_index": 0.69
  }
}
```

---

### 14.3 告警实时推送

**订阅消息（客户端发送）**：

```json
{
  "action": "subscribe",
  "channel": "alerts"
}
```

**服务端推送（触发告警时推送）**：

```json
{
  "channel": "alerts",
  "data": {
    "id": "alert_002",
    "type": "congestion",
    "level": "critical",
    "description": "城东区主干道车辆密度过高，拥堵指数达 0.95",
    "drone_id": "d_001",
    "drone_name": "巡检无人机-01",
    "location": {
      "longitude": 116.3912,
      "latitude": 39.9073
    },
    "snapshot_url": "https://cdn.example.com/snapshots/alert_002.jpg",
    "triggered_at": "2026-03-10T10:02:00Z"
  }
}
```

---

### 14.4 取消订阅

**客户端发送**：

```json
{
  "action": "unsubscribe",
  "channel": "drone_telemetry",
  "drone_id": "d_001"
}
```

**服务端响应**：

```json
{
  "action": "unsubscribed",
  "channel": "drone_telemetry",
  "drone_id": "d_001"
}
```

---

## 附录：接口汇总速查表

| 模块              | 方法     | 路径                                          | 说明                       | 权限                               |
| ----------------- | -------- | --------------------------------------------- | -------------------------- | ---------------------------------- |
| **认证**          | POST     | `/auth/login`                                 | 用户登录                   | 所有人                             |
|                   | POST     | `/auth/refresh`                               | 刷新 Token                 | 所有人                             |
|                   | POST     | `/auth/logout`                                | 退出登录                   | 已登录用户                         |
|                   | PATCH    | `/auth/password`                              | 修改密码                   | 已登录用户                         |
| **企业管理**      | GET      | `/tenants`                                    | 获取企业列表               | super_admin                        |
|                   | GET      | `/tenants/{id}`                               | 获取企业详情               | super_admin                        |
|                   | PATCH    | `/tenants/{id}/status`                        | 冻结/解冻企业              | super_admin                        |
| **用户管理**      | GET      | `/users`                                      | 获取用户列表               | enterprise_admin                   |
|                   | POST     | `/users`                                      | 创建子账号                 | enterprise_admin                   |
|                   | POST     | `/users/invite-codes`                         | 生成邀请码                 | enterprise_admin                   |
|                   | GET      | `/users/{id}`                                 | 获取用户详情               | enterprise_admin / 本人            |
|                   | PUT      | `/users/{id}`                                 | 更新用户信息               | enterprise_admin / 本人            |
|                   | DELETE   | `/users/{id}`                                 | 删除用户                   | enterprise_admin                   |
| **无人机**        | GET      | `/drones`                                     | 获取设备列表               | enterprise_admin / pilot / analyst |
|                   | POST     | `/drones`                                     | 绑定无人机                 | enterprise_admin                   |
|                   | GET      | `/drones/{id}`                                | 获取设备详情               | enterprise_admin / pilot / analyst |
|                   | PATCH    | `/drones/{id}`                                | 更新设备信息               | enterprise_admin                   |
|                   | DELETE   | `/drones/{id}`                                | 解绑无人机                 | enterprise_admin                   |
|                   | GET      | `/drones/{id}/telemetry`                      | 获取实时遥测数据           | enterprise_admin / pilot / analyst |
| **任务**          | GET      | `/tasks`                                      | 获取任务列表               | enterprise_admin / pilot / analyst |
|                   | POST     | `/tasks`                                      | 创建任务                   | enterprise_admin                   |
|                   | GET      | `/tasks/{id}`                                 | 获取任务详情               | enterprise_admin / 负责人          |
|                   | PATCH    | `/tasks/{id}/status`                          | 更新任务状态               | enterprise_admin / 负责人          |
|                   | DELETE   | `/tasks/{id}`                                 | 删除任务                   | enterprise_admin                   |
| **实时监控**      | GET      | `/monitor/map`                                | 全局地图无人机位置         | enterprise_admin / analyst         |
|                   | GET      | `/monitor/drones/{drone_id}`                  | 单机监控舱数据             | enterprise_admin / pilot / analyst |
|                   | POST     | `/monitor/drones/{drone_id}/snapshot-report`  | 导出当前画面报告           | enterprise_admin / pilot / analyst |
| **告警**          | GET      | `/alerts`                                     | 获取告警列表               | enterprise_admin / analyst         |
|                   | GET      | `/alerts/{id}`                                | 获取告警详情               | enterprise_admin / analyst         |
|                   | PATCH    | `/alerts/{id}/status`                         | 更新告警状态               | enterprise_admin / analyst         |
|                   | PATCH    | `/alerts/batch-read`                          | 批量标记已读               | enterprise_admin / analyst         |
| **报告**          | GET      | `/reports`                                    | 获取报告列表               | enterprise_admin / analyst         |
|                   | GET      | `/reports/{id}`                               | 获取报告详情               | enterprise_admin / analyst         |
|                   | POST     | `/reports/{id}/export`                        | 导出报告                   | enterprise_admin / analyst         |
|                   | GET      | `/reports/{id}/recordings`                    | 历史视频录像查询           | enterprise_admin / analyst         |
| **AI 模型**       | GET      | `/models`                                     | 获取模型列表               | enterprise_admin / analyst / super_admin |
|                   | POST     | `/models`                                     | 发布新模型                 | super_admin                        |
|                   | GET      | `/models/{id}`                                | 获取模型详情               | enterprise_admin / analyst / super_admin |
|                   | DELETE   | `/models/{id}`                                | 删除模型                   | super_admin                        |
|                   | POST     | `/models/compare`                             | 发起模型效果对比           | enterprise_admin / analyst / super_admin |
|                   | GET      | `/models/compare/{compare_job_id}/result`     | 获取对比结果               | enterprise_admin / analyst / super_admin |
| **数据大屏**      | GET      | `/dashboard/overview`                         | 今日统计概览               | enterprise_admin / analyst         |
|                   | GET      | `/dashboard/traffic-trend`                    | 交通流量趋势               | enterprise_admin / analyst         |
|                   | GET      | `/dashboard/alert-distribution`               | 告警类型分布               | enterprise_admin / analyst         |
|                   | GET      | `/dashboard/flight-trend`                     | 近7天飞行架次趋势          | enterprise_admin / analyst         |
| **服务套餐**      | GET      | `/plans`                                      | 获取套餐列表               | enterprise_admin                   |
|                   | POST     | `/plans/subscribe`                            | 购买/升级套餐              | enterprise_admin                   |
|                   | GET      | `/plans/current`                              | 获取当前订阅               | enterprise_admin                   |
| **额度管理**      | GET      | `/quota`                                      | 获取额度使用情况           | enterprise_admin                   |
|                   | PATCH    | `/quota/alert-threshold`                      | 更新预警阈值               | enterprise_admin                   |
|                   | GET      | `/quota/usage-logs`                           | 获取额度消耗明细           | enterprise_admin                   |
| **平台驾驶舱**    | GET      | `/platform/dashboard`                         | 平台宏观统计               | super_admin                        |
|                   | GET      | `/platform/tenant-growth`                     | 租户增长趋势               | super_admin                        |
|                   | GET      | `/platform/compute-monitor`                   | 服务器算力监控             | super_admin                        |
| **WebSocket**     | WS       | `wss://api.yourdomain.com/v1/ws`              | 实时遥测/识别/告警推送     | 已登录用户                         |
