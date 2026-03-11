-- ============================================================
--  小目标检测无人机 SaaS 平台 · 数据库初始化脚本
--  数据库：MySQL 8.0+
--  字符集：utf8mb4 / utf8mb4_unicode_ci
--  生成时间：2026-03-10
-- ============================================================

CREATE DATABASE IF NOT EXISTS drone_saas
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE drone_saas;

-- 统一约定：
--   id        VARCHAR(32)  业务主键（如 t_001、u_001、d_001）
--   所有时间字段使用 DATETIME 并存储 UTC 时间
--   软删除通过 status 字段控制，不做物理删除

-- ============================================================
-- 1. 服务套餐表 plans
--    独立建表，供 tenants 外键引用，故先建
-- ============================================================
CREATE TABLE IF NOT EXISTS plans (
    id                   VARCHAR(32)      NOT NULL COMMENT '套餐ID',
    name                 VARCHAR(64)      NOT NULL COMMENT '套餐名称',
    price_monthly        INT UNSIGNED     NOT NULL DEFAULT 0 COMMENT '月价格（分）',
    max_drones           INT              NOT NULL DEFAULT 5  COMMENT '最大无人机数，-1表示无限',
    video_hours_monthly  INT              NOT NULL DEFAULT 200 COMMENT '月视频解析时长（小时），-1无限',
    storage_gb           INT              NOT NULL DEFAULT 100 COMMENT '存储空间（GB），-1无限',
    night_detection      TINYINT(1)       NOT NULL DEFAULT 0  COMMENT '是否支持夜间识别',
    edge_computing       TINYINT(1)       NOT NULL DEFAULT 0  COMMENT '是否支持边缘推理',
    support_level        VARCHAR(32)      NOT NULL DEFAULT '工单支持' COMMENT '支持级别',
    description          VARCHAR(255)     DEFAULT NULL COMMENT '套餐描述',
    is_active            TINYINT(1)       NOT NULL DEFAULT 1  COMMENT '是否上架',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='服务套餐表';

-- ============================================================
-- 2. 企业租户表 tenants
-- ============================================================
CREATE TABLE IF NOT EXISTS tenants (
    id                   VARCHAR(32)      NOT NULL COMMENT '租户ID',
    name                 VARCHAR(128)     NOT NULL COMMENT '企业名称',
    code                 VARCHAR(64)      NOT NULL COMMENT '企业唯一编码',
    admin_email          VARCHAR(128)     NOT NULL COMMENT '管理员邮箱',
    phone                VARCHAR(20)      DEFAULT NULL COMMENT '联系电话',
    address              VARCHAR(255)     DEFAULT NULL COMMENT '企业地址',
    plan_id              VARCHAR(32)      DEFAULT NULL COMMENT '当前套餐ID',
    status               ENUM('active','frozen') NOT NULL DEFAULT 'active' COMMENT '状态',
    freeze_reason        VARCHAR(255)     DEFAULT NULL COMMENT '冻结原因',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expire_at            DATETIME         DEFAULT NULL COMMENT '服务到期时间',
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_code (code),
    UNIQUE KEY uk_admin_email (admin_email),
    KEY idx_status (status),
    KEY idx_plan_id (plan_id),
    CONSTRAINT fk_tenant_plan FOREIGN KEY (plan_id) REFERENCES plans(id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='企业租户表';

-- ============================================================
-- 3. 用户表 users
-- ============================================================
CREATE TABLE IF NOT EXISTS users (
    id                   VARCHAR(32)      NOT NULL COMMENT '用户ID',
    tenant_id            VARCHAR(32)      DEFAULT NULL COMMENT '所属租户ID，超管为NULL',
    username             VARCHAR(128)     NOT NULL COMMENT '用户名（邮箱或手机号）',
    real_name            VARCHAR(64)      NOT NULL COMMENT '真实姓名',
    phone                VARCHAR(20)      DEFAULT NULL COMMENT '手机号',
    email                VARCHAR(128)     DEFAULT NULL COMMENT '邮箱',
    password_hash        VARCHAR(128)     NOT NULL COMMENT '密码哈希（bcrypt）',
    role                 ENUM('super_admin','enterprise_admin','pilot','analyst')
                                          NOT NULL COMMENT '角色',
    avatar_url           VARCHAR(512)     DEFAULT NULL COMMENT '头像URL',
    status               ENUM('active','disabled') NOT NULL DEFAULT 'active' COMMENT '状态',
    last_login_at        DATETIME         DEFAULT NULL COMMENT '最近登录时间',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_username (username),
    KEY idx_tenant_id (tenant_id),
    KEY idx_role (role),
    KEY idx_phone (phone),
    CONSTRAINT fk_user_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='用户表';

-- ============================================================
-- 4. 邀请码表 invite_codes
-- ============================================================
CREATE TABLE IF NOT EXISTS invite_codes (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT COMMENT '自增主键',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '所属租户ID',
    code                 VARCHAR(32)      NOT NULL COMMENT '邀请码',
    role                 ENUM('pilot','analyst') NOT NULL COMMENT '邀请后赋予的角色',
    created_by           VARCHAR(32)      NOT NULL COMMENT '创建人用户ID',
    used_by              VARCHAR(32)      DEFAULT NULL COMMENT '使用人用户ID',
    expire_at            DATETIME         NOT NULL COMMENT '过期时间',
    used_at              DATETIME         DEFAULT NULL COMMENT '使用时间',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_code (code),
    KEY idx_tenant_id (tenant_id),
    KEY idx_expire_at (expire_at),
    CONSTRAINT fk_invite_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE,
    CONSTRAINT fk_invite_creator FOREIGN KEY (created_by) REFERENCES users(id)
) ENGINE=InnoDB COMMENT='邀请码表';

-- ============================================================
-- 5. 边缘计算节点表 edge_nodes
-- ============================================================
CREATE TABLE IF NOT EXISTS edge_nodes (
    id                   VARCHAR(32)      NOT NULL COMMENT '节点ID',
    tenant_id            VARCHAR(32)      DEFAULT NULL COMMENT '所属租户，NULL表示平台公共节点',
    name                 VARCHAR(64)      NOT NULL COMMENT '节点名称',
    type                 ENUM('cloud','edge') NOT NULL DEFAULT 'edge' COMMENT '节点类型',
    gpu_model            VARCHAR(64)      DEFAULT NULL COMMENT 'GPU型号',
    gpu_usage_percent    DECIMAL(5,2)     DEFAULT 0.00 COMMENT 'GPU使用率',
    memory_used_gb       DECIMAL(8,2)     DEFAULT 0.00 COMMENT '已用显存（GB）',
    memory_total_gb      DECIMAL(8,2)     DEFAULT 0.00 COMMENT '总显存（GB）',
    active_streams       SMALLINT         DEFAULT 0 COMMENT '当前活跃视频流数',
    status               ENUM('healthy','degraded','offline') NOT NULL DEFAULT 'offline',
    ip_address           VARCHAR(45)      DEFAULT NULL COMMENT '节点IP',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_status (status)
) ENGINE=InnoDB COMMENT='边缘/云端计算节点表';

-- ============================================================
-- 6. AI 模型表 ai_models
-- ============================================================
CREATE TABLE IF NOT EXISTS ai_models (
    id                   VARCHAR(32)      NOT NULL COMMENT '模型ID',
    name                 VARCHAR(64)      NOT NULL COMMENT '模型名称',
    version              VARCHAR(32)      NOT NULL COMMENT '版本号',
    scene                ENUM('highway','intersection','night','bad_weather','general')
                                          NOT NULL DEFAULT 'general' COMMENT '适用场景',
    description          VARCHAR(512)     DEFAULT NULL COMMENT '模型描述',
    map50                DECIMAL(5,4)     DEFAULT NULL COMMENT 'mAP@0.5',
    map75                DECIMAL(5,4)     DEFAULT NULL COMMENT 'mAP@0.75',
    recall               DECIMAL(5,4)     DEFAULT NULL COMMENT '召回率',
    precision_score      DECIMAL(5,4)     DEFAULT NULL COMMENT '精确率',
    fps                  SMALLINT         DEFAULT NULL COMMENT '推理帧率',
    miss_rate            DECIMAL(5,4)     DEFAULT NULL COMMENT '漏检率',
    size_mb              DECIMAL(8,2)     DEFAULT NULL COMMENT '模型文件大小（MB）',
    file_url             VARCHAR(512)     DEFAULT NULL COMMENT '模型权重文件地址',
    is_default           TINYINT(1)       NOT NULL DEFAULT 0 COMMENT '是否为默认基线模型',
    published_by         VARCHAR(32)      DEFAULT NULL COMMENT '发布人（super_admin）',
    published_at         DATETIME         DEFAULT NULL COMMENT '发布时间',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_scene (scene),
    KEY idx_is_default (is_default)
) ENGINE=InnoDB COMMENT='AI算法模型表';

-- ============================================================
-- 7. 无人机设备表 drones
-- ============================================================
CREATE TABLE IF NOT EXISTS drones (
    id                   VARCHAR(32)      NOT NULL COMMENT '设备ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '所属租户ID',
    name                 VARCHAR(64)      NOT NULL COMMENT '设备名称',
    sn                   VARCHAR(64)      NOT NULL COMMENT '设备SN码',
    model                VARCHAR(64)      DEFAULT NULL COMMENT '设备型号',
    secret_key           VARCHAR(128)     NOT NULL COMMENT '设备绑定密钥（加密存储）',
    status               ENUM('online','offline','in_task') NOT NULL DEFAULT 'offline' COMMENT '在线状态',
    battery_level        TINYINT UNSIGNED DEFAULT NULL COMMENT '电量（%）',
    longitude            DECIMAL(11,7)    DEFAULT NULL COMMENT '当前经度',
    latitude             DECIMAL(10,7)    DEFAULT NULL COMMENT '当前纬度',
    altitude             DECIMAL(8,2)     DEFAULT NULL COMMENT '当前高度（米）',
    compute_mode         ENUM('cloud','edge') NOT NULL DEFAULT 'cloud' COMMENT '计算模式',
    edge_node_id         VARCHAR(32)      DEFAULT NULL COMMENT '边缘节点ID',
    current_task_id      VARCHAR(32)      DEFAULT NULL COMMENT '当前执行任务ID',
    stream_url           VARCHAR(512)     DEFAULT NULL COMMENT 'RTMP推流地址',
    last_heartbeat_at    DATETIME         DEFAULT NULL COMMENT '最近心跳时间',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_tenant_sn (tenant_id, sn),
    KEY idx_tenant_id (tenant_id),
    KEY idx_status (status),
    KEY idx_edge_node_id (edge_node_id),
    CONSTRAINT fk_drone_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE,
    CONSTRAINT fk_drone_edge_node FOREIGN KEY (edge_node_id) REFERENCES edge_nodes(id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='无人机设备表';

-- ============================================================
-- 8. 任务表 tasks
-- ============================================================
CREATE TABLE IF NOT EXISTS tasks (
    id                   VARCHAR(32)      NOT NULL COMMENT '任务ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '所属租户ID',
    name                 VARCHAR(128)     NOT NULL COMMENT '任务名称',
    description          TEXT             DEFAULT NULL COMMENT '任务描述',
    drone_id             VARCHAR(32)      NOT NULL COMMENT '关联无人机ID',
    assignee_id          VARCHAR(32)      NOT NULL COMMENT '指派员工ID',
    model_id             VARCHAR(32)      DEFAULT NULL COMMENT '使用的AI模型ID',
    status               ENUM('pending','in_progress','completed','cancelled')
                                          NOT NULL DEFAULT 'pending' COMMENT '任务状态',
    scheduled_at         DATETIME         NOT NULL COMMENT '计划开始时间',
    started_at           DATETIME         DEFAULT NULL COMMENT '实际开始时间',
    completed_at         DATETIME         DEFAULT NULL COMMENT '完成时间',
    remark               VARCHAR(512)     DEFAULT NULL COMMENT '备注',
    created_by           VARCHAR(32)      NOT NULL COMMENT '创建人ID',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_status (status),
    KEY idx_drone_id (drone_id),
    KEY idx_assignee_id (assignee_id),
    KEY idx_scheduled_at (scheduled_at),
    CONSTRAINT fk_task_tenant   FOREIGN KEY (tenant_id)   REFERENCES tenants(id)    ON DELETE CASCADE,
    CONSTRAINT fk_task_drone    FOREIGN KEY (drone_id)    REFERENCES drones(id)     ON DELETE RESTRICT,
    CONSTRAINT fk_task_assignee FOREIGN KEY (assignee_id) REFERENCES users(id)      ON DELETE RESTRICT,
    CONSTRAINT fk_task_model    FOREIGN KEY (model_id)    REFERENCES ai_models(id)  ON DELETE SET NULL,
    CONSTRAINT fk_task_creator  FOREIGN KEY (created_by)  REFERENCES users(id)
) ENGINE=InnoDB COMMENT='巡检任务表';

-- ============================================================
-- 9. 任务航点表 task_waypoints
-- ============================================================
CREATE TABLE IF NOT EXISTS task_waypoints (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    task_id              VARCHAR(32)      NOT NULL COMMENT '任务ID',
    seq                  SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT '航点序号',
    longitude            DECIMAL(11,7)    NOT NULL COMMENT '经度',
    latitude             DECIMAL(10,7)    NOT NULL COMMENT '纬度',
    altitude             DECIMAL(8,2)     NOT NULL DEFAULT 100 COMMENT '飞行高度（米）',
    PRIMARY KEY (id),
    KEY idx_task_id (task_id),
    CONSTRAINT fk_waypoint_task FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='任务航点表';

-- ============================================================
-- 10. 告警表 alerts
-- ============================================================
CREATE TABLE IF NOT EXISTS alerts (
    id                   VARCHAR(32)      NOT NULL COMMENT '告警ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '所属租户ID',
    type                 ENUM('illegal_parking','congestion','intrusion','other')
                                          NOT NULL COMMENT '告警类型',
    description          VARCHAR(512)     DEFAULT NULL COMMENT '告警描述',
    level                ENUM('info','warning','critical') NOT NULL DEFAULT 'warning' COMMENT '告警级别',
    status               ENUM('unread','read','resolved') NOT NULL DEFAULT 'unread' COMMENT '处理状态',
    drone_id             VARCHAR(32)      DEFAULT NULL COMMENT '触发告警的无人机ID',
    task_id              VARCHAR(32)      DEFAULT NULL COMMENT '关联任务ID',
    longitude            DECIMAL(11,7)    DEFAULT NULL COMMENT '告警地点经度',
    latitude             DECIMAL(10,7)    DEFAULT NULL COMMENT '告警地点纬度',
    snapshot_url         VARCHAR(512)     DEFAULT NULL COMMENT '抓帧截图URL',
    video_clip_url       VARCHAR(512)     DEFAULT NULL COMMENT '视频片段URL',
    -- AI 识别数据
    object_type          VARCHAR(32)      DEFAULT NULL COMMENT '识别目标类型',
    confidence           DECIMAL(5,4)     DEFAULT NULL COMMENT '置信度',
    bbox_x               INT              DEFAULT NULL COMMENT '检测框X',
    bbox_y               INT              DEFAULT NULL COMMENT '检测框Y',
    bbox_width           INT              DEFAULT NULL COMMENT '检测框宽度',
    bbox_height          INT              DEFAULT NULL COMMENT '检测框高度',
    -- 处理信息
    resolved_by          VARCHAR(32)      DEFAULT NULL COMMENT '处理人ID',
    resolved_at          DATETIME         DEFAULT NULL COMMENT '处理时间',
    remark               VARCHAR(512)     DEFAULT NULL COMMENT '处理备注',
    triggered_at         DATETIME         NOT NULL COMMENT '告警触发时间',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_type (type),
    KEY idx_status (status),
    KEY idx_level (level),
    KEY idx_drone_id (drone_id),
    KEY idx_task_id (task_id),
    KEY idx_triggered_at (triggered_at),
    CONSTRAINT fk_alert_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE,
    CONSTRAINT fk_alert_drone  FOREIGN KEY (drone_id)  REFERENCES drones(id)  ON DELETE SET NULL,
    CONSTRAINT fk_alert_task   FOREIGN KEY (task_id)   REFERENCES tasks(id)   ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='智能告警表';

-- ============================================================
-- 11. 任务报告表 reports
-- ============================================================
CREATE TABLE IF NOT EXISTS reports (
    id                      VARCHAR(32)   NOT NULL COMMENT '报告ID',
    tenant_id               VARCHAR(32)   NOT NULL COMMENT '所属租户ID',
    task_id                 VARCHAR(32)   NOT NULL COMMENT '关联任务ID',
    drone_id                VARCHAR(32)   NOT NULL COMMENT '执行无人机ID',
    flight_duration_min     INT UNSIGNED  DEFAULT 0 COMMENT '飞行时长（分钟）',
    flight_distance_km      DECIMAL(8,2)  DEFAULT 0.00 COMMENT '飞行距离（公里）',
    vehicle_count           INT UNSIGNED  DEFAULT 0 COMMENT '累计检测车辆数',
    pedestrian_count        INT UNSIGNED  DEFAULT 0 COMMENT '累计检测行人数',
    alert_count             INT UNSIGNED  DEFAULT 0 COMMENT '告警次数',
    peak_congestion_index   DECIMAL(4,2)  DEFAULT 0.00 COMMENT '峰值拥堵指数（0~1）',
    created_at              DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_task_id (task_id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_drone_id (drone_id),
    KEY idx_created_at (created_at),
    CONSTRAINT fk_report_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE,
    CONSTRAINT fk_report_task   FOREIGN KEY (task_id)   REFERENCES tasks(id)   ON DELETE CASCADE,
    CONSTRAINT fk_report_drone  FOREIGN KEY (drone_id)  REFERENCES drones(id)  ON DELETE RESTRICT
) ENGINE=InnoDB COMMENT='任务报告汇总表';

-- ============================================================
-- 12. 报告时间线数据表 report_timeline
-- ============================================================
CREATE TABLE IF NOT EXISTS report_timeline (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    report_id            VARCHAR(32)      NOT NULL COMMENT '报告ID',
    time_point           TIME             NOT NULL COMMENT '时间节点（HH:MM）',
    vehicle_count        INT UNSIGNED     DEFAULT 0 COMMENT '该时间点车辆数',
    pedestrian_count     INT UNSIGNED     DEFAULT 0 COMMENT '该时间点行人数',
    congestion_index     DECIMAL(4,2)     DEFAULT 0.00 COMMENT '拥堵指数',
    PRIMARY KEY (id),
    KEY idx_report_id (report_id),
    CONSTRAINT fk_timeline_report FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='报告时间线数据（用于折线图）';

-- ============================================================
-- 13. 报告关键截图表 report_snapshots
-- ============================================================
CREATE TABLE IF NOT EXISTS report_snapshots (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    report_id            VARCHAR(32)      NOT NULL COMMENT '报告ID',
    snapshot_url         VARCHAR(512)     NOT NULL COMMENT '截图URL',
    description          VARCHAR(255)     DEFAULT NULL COMMENT '截图描述',
    captured_at          DATETIME         NOT NULL COMMENT '截图时间',
    PRIMARY KEY (id),
    KEY idx_report_id (report_id),
    CONSTRAINT fk_snapshot_report FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='报告关键截图表';

-- ============================================================
-- 14. 飞行轨迹表 report_trajectory
--     数据量大，生产环境建议分区或迁移至时序数据库
-- ============================================================
CREATE TABLE IF NOT EXISTS report_trajectory (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    report_id            VARCHAR(32)      NOT NULL COMMENT '报告ID',
    longitude            DECIMAL(11,7)    NOT NULL COMMENT '经度',
    latitude             DECIMAL(10,7)    NOT NULL COMMENT '纬度',
    altitude             DECIMAL(8,2)     DEFAULT NULL COMMENT '高度（米）',
    recorded_at          DATETIME(3)      NOT NULL COMMENT '记录时间（毫秒精度）',
    PRIMARY KEY (id),
    KEY idx_report_id (report_id),
    KEY idx_recorded_at (recorded_at),
    CONSTRAINT fk_trajectory_report FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='飞行轨迹坐标表';

-- ============================================================
-- 15. 视频录像表 recordings
-- ============================================================
CREATE TABLE IF NOT EXISTS recordings (
    id                   VARCHAR(32)      NOT NULL COMMENT '录像ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '所属租户ID',
    report_id            VARCHAR(32)      DEFAULT NULL COMMENT '关联报告ID',
    drone_id             VARCHAR(32)      NOT NULL COMMENT '无人机ID',
    task_id              VARCHAR(32)      DEFAULT NULL COMMENT '关联任务ID',
    start_at             DATETIME         NOT NULL COMMENT '录像开始时间',
    end_at               DATETIME         DEFAULT NULL COMMENT '录像结束时间',
    duration_min         INT UNSIGNED     DEFAULT 0 COMMENT '时长（分钟）',
    play_url             VARCHAR(512)     DEFAULT NULL COMMENT 'HLS播放地址',
    size_mb              INT UNSIGNED     DEFAULT 0 COMMENT '文件大小（MB）',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_report_id (report_id),
    KEY idx_drone_id (drone_id),
    KEY idx_task_id (task_id),
    KEY idx_start_at (start_at),
    CONSTRAINT fk_recording_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE,
    CONSTRAINT fk_recording_drone  FOREIGN KEY (drone_id)  REFERENCES drones(id)  ON DELETE RESTRICT,
    CONSTRAINT fk_recording_report FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='视频录像表';

-- ============================================================
-- 16. 模型效果对比任务表 model_compare_jobs
-- ============================================================
CREATE TABLE IF NOT EXISTS model_compare_jobs (
    id                      VARCHAR(32)   NOT NULL COMMENT '对比任务ID',
    tenant_id               VARCHAR(32)   NOT NULL COMMENT '发起租户ID',
    model_a_id              VARCHAR(32)   NOT NULL COMMENT '模型A ID',
    model_b_id              VARCHAR(32)   NOT NULL COMMENT '模型B ID',
    video_url               VARCHAR(512)  DEFAULT NULL COMMENT '测试视频URL，NULL则用默认',
    status                  ENUM('pending','processing','completed','failed')
                                          NOT NULL DEFAULT 'pending' COMMENT '任务状态',
    -- 模型A结果
    result_a_map50          DECIMAL(5,4)  DEFAULT NULL,
    result_a_miss_rate      DECIMAL(5,4)  DEFAULT NULL,
    result_a_fps            SMALLINT      DEFAULT NULL,
    result_a_video_url      VARCHAR(512)  DEFAULT NULL COMMENT '模型A结果视频',
    -- 模型B结果
    result_b_map50          DECIMAL(5,4)  DEFAULT NULL,
    result_b_miss_rate      DECIMAL(5,4)  DEFAULT NULL,
    result_b_fps            SMALLINT      DEFAULT NULL,
    result_b_video_url      VARCHAR(512)  DEFAULT NULL COMMENT '模型B结果视频',
    -- 汇总
    miss_rate_improvement   VARCHAR(16)   DEFAULT NULL COMMENT '漏检率提升幅度',
    map50_improvement       VARCHAR(16)   DEFAULT NULL COMMENT 'mAP50提升幅度',
    created_by              VARCHAR(32)   NOT NULL COMMENT '创建人ID',
    created_at              DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at            DATETIME      DEFAULT NULL COMMENT '完成时间',
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_status (status),
    CONSTRAINT fk_compare_tenant   FOREIGN KEY (tenant_id)  REFERENCES tenants(id)   ON DELETE CASCADE,
    CONSTRAINT fk_compare_model_a  FOREIGN KEY (model_a_id) REFERENCES ai_models(id) ON DELETE RESTRICT,
    CONSTRAINT fk_compare_model_b  FOREIGN KEY (model_b_id) REFERENCES ai_models(id) ON DELETE RESTRICT
) ENGINE=InnoDB COMMENT='模型效果对比任务表';

-- ============================================================
-- 17. 订单表 orders
-- ============================================================
CREATE TABLE IF NOT EXISTS orders (
    id                   VARCHAR(32)      NOT NULL COMMENT '订单ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '租户ID',
    plan_id              VARCHAR(32)      NOT NULL COMMENT '套餐ID',
    duration_months      TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '购买时长（月）',
    amount               INT UNSIGNED     NOT NULL COMMENT '订单金额（分）',
    currency             VARCHAR(8)       NOT NULL DEFAULT 'CNY' COMMENT '货币',
    payment_method       ENUM('alipay','wechat','transfer') NOT NULL COMMENT '支付方式',
    status               ENUM('pending','paid','cancelled','refunded')
                                          NOT NULL DEFAULT 'pending' COMMENT '订单状态',
    pay_url              VARCHAR(512)     DEFAULT NULL COMMENT '支付跳转URL',
    paid_at              DATETIME         DEFAULT NULL COMMENT '支付时间',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_status (status),
    KEY idx_created_at (created_at),
    CONSTRAINT fk_order_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE RESTRICT,
    CONSTRAINT fk_order_plan   FOREIGN KEY (plan_id)   REFERENCES plans(id)   ON DELETE RESTRICT
) ENGINE=InnoDB COMMENT='订单表';

-- ============================================================
-- 18. 订阅记录表 subscriptions
-- ============================================================
CREATE TABLE IF NOT EXISTS subscriptions (
    id                   VARCHAR(32)      NOT NULL COMMENT '订阅ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '租户ID',
    plan_id              VARCHAR(32)      NOT NULL COMMENT '套餐ID',
    order_id             VARCHAR(32)      DEFAULT NULL COMMENT '关联订单ID',
    status               ENUM('active','expired','cancelled') NOT NULL DEFAULT 'active',
    started_at           DATETIME         NOT NULL COMMENT '开始时间',
    expire_at            DATETIME         NOT NULL COMMENT '到期时间',
    auto_renew           TINYINT(1)       NOT NULL DEFAULT 1 COMMENT '是否自动续费',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_status (status),
    KEY idx_expire_at (expire_at),
    CONSTRAINT fk_sub_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE,
    CONSTRAINT fk_sub_plan   FOREIGN KEY (plan_id)   REFERENCES plans(id)   ON DELETE RESTRICT,
    CONSTRAINT fk_sub_order  FOREIGN KEY (order_id)  REFERENCES orders(id)  ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='套餐订阅记录表';

-- ============================================================
-- 19. 服务额度表 quota
--     每个租户一条记录，按账期重置
-- ============================================================
CREATE TABLE IF NOT EXISTS quota (
    id                      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    tenant_id               VARCHAR(32)     NOT NULL COMMENT '租户ID',
    billing_cycle_start     DATE            NOT NULL COMMENT '账期开始日期',
    billing_cycle_end       DATE            NOT NULL COMMENT '账期结束日期',
    video_hours_total       INT             NOT NULL DEFAULT 0 COMMENT '视频解析总时长（小时），-1无限',
    video_hours_used        DECIMAL(10,2)   NOT NULL DEFAULT 0.00 COMMENT '已使用时长',
    storage_gb_total        INT             NOT NULL DEFAULT 0 COMMENT '存储总空间（GB），-1无限',
    storage_gb_used         DECIMAL(10,2)   NOT NULL DEFAULT 0.00 COMMENT '已使用空间',
    api_calls_total         INT             NOT NULL DEFAULT 0 COMMENT 'API调用总次数，-1无限',
    api_calls_used          INT UNSIGNED    NOT NULL DEFAULT 0 COMMENT '已调用次数',
    alert_threshold_percent TINYINT UNSIGNED NOT NULL DEFAULT 80 COMMENT '预警阈值（%）',
    updated_at              DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_tenant_cycle (tenant_id, billing_cycle_start),
    KEY idx_tenant_id (tenant_id),
    CONSTRAINT fk_quota_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='服务额度表';

-- ============================================================
-- 20. 额度消耗明细表 quota_usage_logs
-- ============================================================
CREATE TABLE IF NOT EXISTS quota_usage_logs (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '租户ID',
    type                 ENUM('video_hours','storage_gb','api_calls') NOT NULL COMMENT '消耗类型',
    amount               DECIMAL(10,4)    NOT NULL COMMENT '消耗量',
    description          VARCHAR(255)     DEFAULT NULL COMMENT '消耗说明',
    task_id              VARCHAR(32)      DEFAULT NULL COMMENT '关联任务ID',
    drone_id             VARCHAR(32)      DEFAULT NULL COMMENT '关联无人机ID',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_type (type),
    KEY idx_created_at (created_at),
    KEY idx_task_id (task_id),
    CONSTRAINT fk_usage_tenant FOREIGN KEY (tenant_id) REFERENCES tenants(id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='额度消耗明细日志';

-- ============================================================
-- 21. 设备遥测快照表 drone_telemetry_snapshots
--     记录每次心跳的遥测数据，可按租户+日期分区
--     高频写入场景建议结合 InfluxDB / TDengine 等时序库
-- ============================================================
CREATE TABLE IF NOT EXISTS drone_telemetry_snapshots (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    drone_id             VARCHAR(32)      NOT NULL COMMENT '无人机ID',
    tenant_id            VARCHAR(32)      NOT NULL COMMENT '租户ID',
    battery_level        TINYINT UNSIGNED DEFAULT NULL COMMENT '电量（%）',
    speed_ms             DECIMAL(6,2)     DEFAULT NULL COMMENT '速度（m/s）',
    altitude             DECIMAL(8,2)     DEFAULT NULL COMMENT '高度（米）',
    longitude            DECIMAL(11,7)    DEFAULT NULL,
    latitude             DECIMAL(10,7)    DEFAULT NULL,
    signal_strength      SMALLINT         DEFAULT NULL COMMENT '信号强度（dBm）',
    temperature_celsius  DECIMAL(5,2)     DEFAULT NULL COMMENT '机体温度（℃）',
    recorded_at          DATETIME(3)      NOT NULL COMMENT '记录时间',
    PRIMARY KEY (id),
    KEY idx_drone_id (drone_id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_recorded_at (recorded_at)
) ENGINE=InnoDB COMMENT='无人机遥测数据快照（心跳记录）';

-- ============================================================
-- 22. 系统操作日志表 operation_logs
--     记录关键操作，满足审计需求
-- ============================================================
CREATE TABLE IF NOT EXISTS operation_logs (
    id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
    tenant_id            VARCHAR(32)      DEFAULT NULL COMMENT '租户ID，超管操作可为NULL',
    operator_id          VARCHAR(32)      NOT NULL COMMENT '操作人ID',
    operator_role        VARCHAR(32)      NOT NULL COMMENT '操作人角色',
    action               VARCHAR(64)      NOT NULL COMMENT '操作类型，如 FREEZE_TENANT / DELETE_USER',
    target_type          VARCHAR(32)      DEFAULT NULL COMMENT '操作对象类型，如 tenant / user / drone',
    target_id            VARCHAR(32)      DEFAULT NULL COMMENT '操作对象ID',
    detail               JSON             DEFAULT NULL COMMENT '操作详情（变更前后值）',
    ip_address           VARCHAR(45)      DEFAULT NULL COMMENT '操作者IP',
    created_at           DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tenant_id (tenant_id),
    KEY idx_operator_id (operator_id),
    KEY idx_action (action),
    KEY idx_created_at (created_at)
) ENGINE=InnoDB COMMENT='系统操作审计日志';

-- ============================================================
-- 初始化数据
-- ============================================================

-- 插入默认服务套餐
INSERT INTO plans (id, name, price_monthly, max_drones, video_hours_monthly, storage_gb,
                   night_detection, edge_computing, support_level, description)
VALUES
('plan_basic',        '基础版',   299900,  5, 200,  100, 0, 0, '工单支持', '适合小规模巡检，仅支持白天识别'),
('plan_professional', '专业版',   899900, 20, 1000, 500, 1, 1, '专属客服', '支持夜间红外识别、边缘推理，适合中大型企业'),
('plan_enterprise',   '旗舰版',        0, -1,   -1,  -1, 1, 1, '一对一驻场', '无限额度，私有化部署，联系商务定制');

-- 插入默认 AI 基线模型
INSERT INTO ai_models (id, name, version, scene, description, map50, map75, recall,
                        precision_score, fps, miss_rate, size_mb, is_default, published_at)
VALUES
('model_001', 'YOLOv8-原生',    '8.0.0', 'general',  '标准YOLOv8基线模型',                   0.7430, 0.6210, 0.8100, 0.7850, 35, 0.2570, 22.4, 1, '2024-06-01 00:00:00'),
('model_002', '小目标增强-v1.0','1.0.0', 'highway',  '高空高速公路场景初版优化模型',         0.8650, 0.7920, 0.8890, 0.8720, 30, 0.1110, 38.6, 0, '2025-06-01 00:00:00'),
('model_003', '小目标增强-v2.1','2.1.0', 'highway',  '针对高空高速公路场景优化，漏检率降低62%',0.9210, 0.8670, 0.9350, 0.9120, 28, 0.0650, 45.2, 0, '2025-12-01 00:00:00'),
('model_004', '夜间红外增强-v1.0','1.0.0','night',   '夜间红外识别场景专用模型',             0.8820, 0.8010, 0.9020, 0.8780, 24, 0.0980, 52.1, 0, '2025-09-01 00:00:00');

-- 插入平台公共云端推理节点
INSERT INTO edge_nodes (id, tenant_id, name, type, gpu_model, memory_total_gb, status)
VALUES
('gpu_node_01', NULL, 'GPU推理节点-01', 'cloud', 'NVIDIA A100', 80.0, 'healthy'),
('gpu_node_02', NULL, 'GPU推理节点-02', 'cloud', 'NVIDIA A100', 80.0, 'healthy');

-- 插入平台超级管理员账号（密码：Admin@123456，实际部署请修改）
-- password_hash 为 bcrypt 加密示例值，请在应用层生成后替换
INSERT INTO users (id, tenant_id, username, real_name, phone, email,
                   password_hash, role, status)
VALUES
('u_super_001', NULL, 'superadmin@platform.com', '平台超管', '13800000000',
 'superadmin@platform.com',
 '$2b$12$NB8cXacK1QUb.cpxbeRDdOPLN5gNi7Dr5PlmgDclwxJqmrIZwYhj.',
 'super_admin', 'active');
