-- ==========================================================
-- 建表层（DDL）
-- 包括：用户、视频、分类、互动、动态、消息、点赞、投币、收藏、转发、弹幕、热门、每周必看等
-- ==========================================================

CREATE DATABASE IF NOT EXISTS minibili;
USE minibili;
-------------------------------------------------------------------------------------------
                                -- 用户表--
-------------------------------------------------------------------------------------------
-- 创建用户表
CREATE TABLE `user` (
    UID             CHAR(100) NOT NULL PRIMARY KEY,      -- UID
    uname          CHAR(20)  NOT NULL UNIQUE,           -- 用户名，不可重复
    level           TINYINT UNSIGNED NOT NULL DEFAULT 0, -- 等级 0-6
    coin            DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- 硬币余额，支持小数
    gender          CHAR(2) NULL,                        -- 性别：男/女
    following       INT UNSIGNED NOT NULL DEFAULT 0,     -- 关注数
    follower        BIGINT UNSIGNED NOT NULL DEFAULT 0,  -- 粉丝数
    submissions     INT UNSIGNED NOT NULL DEFAULT 0,     -- 投稿数
    collection      INT UNSIGNED NOT NULL DEFAULT 0,     -- 合集数
    likes           BIGINT UNSIGNED NOT NULL DEFAULT 0,  -- 获赞总数
    view            BIGINT UNSIGNED NOT NULL DEFAULT 0,  -- 播放总数
    signature       VARCHAR(255) NULL,                   -- 用户签名
    VIP      VARCHAR(10) NOT NULL DEFAULT '非大会员',     -- 是否是大会员
    CONSTRAINT user_chk_1 CHECK (gender IN ('男','女','保密')),
    CONSTRAINT user_chk_2 CHECK (level < 7),
    CONSTRAINT user_chk_3 CHECK (VIP IN ('大会员', '非大会员'))
);

-------------------------------------------------------------------------------------------
                                -- 视频表--
-------------------------------------------------------------------------------------------
-- 创建视频分类表
CREATE TABLE videoCategory (
    categoryid INT UNSIGNED NOT NULL PRIMARY KEY, -- 分类编号
    categoryname VARCHAR(20) NOT NULL UNIQUE -- 分类名称
);

-- 创建视频表
CREATE TABLE video (
    BV             CHAR(20) NOT NULL PRIMARY KEY,      -- 视频编号
    title          VARCHAR(255) NOT NULL,              -- 视频标题
    plays          BIGINT UNSIGNED NOT NULL DEFAULT 0, -- 播放次数
    danmus         INT UNSIGNED NOT NULL DEFAULT 0,       -- 弹幕数
    likes          BIGINT UNSIGNED NOT NULL DEFAULT 0, -- 点赞数
    coins          DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- 硬币余额，支持小数
    favorites      BIGINT UNSIGNED NOT NULL DEFAULT 0,-- 收藏数
    shares         BIGINT UNSIGNED NOT NULL DEFAULT 0, -- 转发数
    UID            CHAR(100) NOT NULL,                 -- 上传用户ID
    categoryid     INT UNSIGNED NOT NULL,              -- 分类编号
    duration       INT UNSIGNED NOT NULL,              -- 视频时长
    uploadDate     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 上传日期
    description    TEXT NULL,                          -- 视频简介
    is_popular     VARCHAR(2) NOT NULL DEFAULT '否',   -- 是否是热门
    no_reprint     VARCHAR(2) NOT NULL DEFAULT '否',   -- 是否未经作者授权禁止转载

    FOREIGN KEY (UID) REFERENCES user(UID)             -- 外键关联用户表
        ON DELETE RESTRICT                             -- 如果尝试删除user表中的用户，而该用户在video表中有相关视频，则删除操作将被拒绝
        ON UPDATE RESTRICT,                            -- 如果尝试更新user表中的UID，而该用户在video表中有相关视频，则更新操作将被拒绝

    FOREIGN KEY (categoryid) REFERENCES videoCategory(categoryid) -- 外键关联分类表
        ON DELETE RESTRICT                             -- 如果尝试删除videoCategory表中的分类，而该分类在video表中有相关视频，则删除操作将被拒绝
        ON UPDATE RESTRICT,                            -- 如果尝试更新videoCategory表中的categoryid，而该分类在video表中有相关视频，则更新操作将被拒绝

    CONSTRAINT video_chk_1 CHECK (is_popular IN ('是', '否')), -- 检查是否是热门
    CONSTRAINT video_chk_2 CHECK (no_reprint IN ('是', '否'))  -- 检查是否未经作者授权禁止转载
);

-- 点赞表
CREATE TABLE likes (
    likeid         bigint NOT NULL AUTO_INCREMENT PRIMARY KEY,     -- 点赞id（第几个赞）
    likerUID      CHAR(100) NOT NULL,                   -- 点赞用户
    UID            CHAR(100) NOT NULL,                 -- 被点赞的用户ID（视频上传者）
    BV             CHAR(20) NOT NULL,                  -- 视频ID
    likeDate       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 点赞日期，默认为当前时间

    FOREIGN KEY (likerUID) REFERENCES user(UID)        -- 外键关联点赞用户
        ON DELETE CASCADE                              -- 如果点赞用户被删除，相关点赞记录也被删除
        ON UPDATE RESTRICT,
    FOREIGN KEY (UID) REFERENCES user(UID)             -- 外键关联被点赞用户
        ON DELETE CASCADE                              -- 如果被点赞用户被删除，相关点赞记录也被删除
        ON UPDATE RESTRICT,
    FOREIGN KEY (BV) REFERENCES video(BV)              -- 外键关联视频
        ON DELETE CASCADE                              -- 如果视频被删除，相关点赞记录也被删除
        ON UPDATE RESTRICT
);

-- 创建投币表
CREATE TABLE coin (
    coinID       CHAR(10) NOT NULL  KEY,      -- 投币记录
    UID          CHAR(100) NOT NULL,                 -- 用户UID
    BV           CHAR(20) NOT NULL,                  -- BV号
    coinCount    INT UNSIGNED NOT NULL ,              -- 投币数量(0,1,2默认是1)
    coinTime    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 投币时间，默认为当前时间

    FOREIGN KEY (UID) REFERENCES user(UID)           -- 外键关联用户表
        ON DELETE CASCADE                           -- 如果用户被删除，相关投币记录也被删除
        ON UPDATE RESTRICT,                          -- 如果尝试更新user表中的UID，而该用户在coin表中有相关投币记录，则更新操作将被拒绝

    FOREIGN KEY (BV) REFERENCES video(BV)            -- 外键关联视频表
        ON DELETE CASCADE                         -- 如果视频被删除，相关投币记录也被删除
        ON UPDATE RESTRICT,                          -- 如果尝试更新video表中的BV，而该视频在coin表中有相关投币记录，则更新操作将被拒绝

    CONSTRAINT coin_chk_1 CHECK (coinCount > 0)     -- 确保投币数量大于0
);

-- 创建收藏表
CREATE TABLE favorite (
    favoriteID   CHAR(10) NOT NULL  PRIMARY KEY,      -- 收藏记录
    UID          CHAR(100) NOT NULL,                 -- 用户UID
    BV           CHAR(20) NOT NULL,                  -- BV号
    favoriteTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 收藏时间，默认为当前时间

    FOREIGN KEY (UID) REFERENCES user(UID)           -- 外键关联用户表
        ON DELETE CASCADE                           -- 如果尝试删除user表中的用户，则删除该用户的所有收藏记录
        ON UPDATE RESTRICT,                          -- 如果尝试更新user表中的UID，而该用户在favorite表中有相关收藏记录，则更新操作将被拒绝

    FOREIGN KEY (BV) REFERENCES video(BV)            -- 外键关联视频表
        ON DELETE CASCADE                         -- 如果尝试删除video表中的视频，则删除该视频的所有收藏记录
        ON UPDATE RESTRICT                           -- 如果尝试更新video表中的BV，而该视频在favorite表中有相关收藏记录，则更新操作将被拒绝
);

-- 创建转发表
CREATE TABLE shares (
    shareID       bigint NOT NULL AUTO_INCREMENT PRIMARY KEY, -- 转发记录
    UID           CHAR(100) NOT NULL,                 -- 转发用户UID
    BV            CHAR(20) NOT NULL,                  -- 被转发的视频的唯一标识符
    shareDate     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 转发日期，默认为当前时间
    shareContent  VARCHAR(255) NULL,                  -- 转发时添加的内容或评论

    FOREIGN KEY (UID) REFERENCES user(UID)            -- 外键关联用户表
        ON DELETE CASCADE                             -- 如果转发用户被删除，相关转发记录也被删除
        ON UPDATE RESTRICT,
    FOREIGN KEY (BV) REFERENCES video(BV)             -- 外键关联视频表
        ON DELETE CASCADE                             -- 如果视频被删除，相关转发记录也被删除
        ON UPDATE RESTRICT
);

-- 弹幕表
CREATE TABLE danmu (
    danmuID        bigint NOT NULL AUTO_INCREMENT PRIMARY KEY,     -- 弹幕ID（自增主键）
    BV             CHAR(20) NOT NULL,                 -- 视频ID
    danmuDate      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 弹幕发送时间，默认为当前时间
    danmuContent   VARCHAR(255) NOT NULL,             -- 弹幕内容
    danmuTime      VARCHAR(8) NOT NULL,               -- 弹幕在视频中的时间点（格式00:00:00）
    danmuColor     VARCHAR(10) NOT NULL,              -- 弹幕颜色
    danmuSize      INT NOT NULL,                      -- 弹幕字体大小（10-170）
    danmuType      VARCHAR(10) NOT NULL DEFAULT '滚动', -- 弹幕类型（如滚动、固定，默认滚动）
    danmuPosition  VARCHAR(10) NOT NULL,              -- 弹幕位置(10,25,50,75,100)
    danmuOpacity   INT NOT NULL,                      -- 弹幕透明度（10-100）
    danmuSpeed     VARCHAR(10) NOT NULL DEFAULT '适中', -- 弹幕速度（极慢，较慢，适中，较快，极快）

    FOREIGN KEY (BV) REFERENCES video(BV)             -- 外键关联到video表的BV字段
        ON DELETE CASCADE,                             -- 当对应的视频被删除时，相关的弹幕记录也会被自动删除

    CONSTRAINT danmu_chk_type CHECK (danmuType IN ('滚动', '固定')), -- 弹幕类型只能是“滚动”或“固定”
    CONSTRAINT danmu_chk_position CHECK (danmuPosition IN ('10', '25', '50', '75', '100')), -- 弹幕位置只能是10,25,50,75,100
    CONSTRAINT danmu_chk_speed CHECK (danmuSpeed IN ('极慢', '较慢', '适中', '较快', '极快')), -- 弹幕速度只能是极慢，较慢，适中，较快，极快
    CONSTRAINT danmu_chk_size CHECK (danmuSize BETWEEN 10 AND 170), -- 弹幕字体大小只能在10到170之间
    CONSTRAINT danmu_chk_opacity CHECK (danmuOpacity BETWEEN 10 AND 100) -- 弹幕透明度只能在10到100之间
);


--评论表（支持楼中楼）
CREATE TABLE comment (
    commentId INT NOT NULL PRIMARY KEY AUTO_INCREMENT,   -- 评论ID
    BV CHAR(20) NOT NULL,                                -- 视频BV号
    UID CHAR(100) NOT NULL,                              -- 评论者UID（关联用户表）
    content VARCHAR(255) NOT NULL,                       -- 评论内容
    userLevel INT NOT NULL,                              -- 用户等级(1-6)
    commentTime DATETIME NOT NULL,                       -- 评论时间
    ip VARCHAR(20) NOT NULL,                             -- 评论ip地址（格式：上海，广东）
    likeCount INT NOT NULL DEFAULT 0,                    -- 评论点赞数
    replyCount INT NOT NULL DEFAULT 0,                   -- 评论回复数
    commentFloor VARCHAR(20) NOT NULL,                           -- 评论楼层(NO.0001)
    parentId INT DEFAULT NULL,                           -- 父评论ID，用于实现楼中楼

    CONSTRAINT comment_chk_1 CHECK (userLevel < 7),      -- 用户等级限制

    FOREIGN KEY (BV) REFERENCES video(BV) ON DELETE CASCADE,    -- 外键关联视频表
    FOREIGN KEY (UID) REFERENCES user(UID) ON DELETE CASCADE    -- 外键关联用户表
);

-- 综合热门表
CREATE TABLE popularVideo (
    BV          CHAR(20) NOT NULL PRIMARY KEY, -- 视频BV号
    title       VARCHAR(255) NOT NULL,         -- 视频名字
    uname       VARCHAR(100) NOT NULL,          -- UP主名字
    plays       BIGINT UNSIGNED NOT NULL DEFAULT 0, -- 播放量
    danmus      INT UNSIGNED NOT NULL DEFAULT 0,    -- 弹幕数
    is_popular  VARCHAR(2) NOT NULL DEFAULT '是',  -- 是否热门
    hotTag      VARCHAR(50) NULL,             -- 热门标签，可以为空

    FOREIGN KEY (BV) REFERENCES video(BV) ON DELETE CASCADE ON UPDATE RESTRICT,

    CONSTRAINT pop_chk_1 CHECK (is_popular IN ('是', '否'))
);

-- 每周必看表
CREATE TABLE weeklyMustWatch (
    BV          CHAR(20) NOT NULL PRIMARY KEY, -- 视频BV号
    title       VARCHAR(255) NOT NULL,         -- 视频名字
    uname     VARCHAR(100) NOT NULL,           -- UP主名字
    plays       BIGINT UNSIGNED NOT NULL DEFAULT 0, -- 播放量
    danmus      INT UNSIGNED NOT NULL DEFAULT 0,    -- 弹幕数
    is_popular  VARCHAR(2) NOT NULL DEFAULT '是',  -- 是否热门
    hotComment  TEXT NOT NULL,                    -- 热评内容，可以为空

    FOREIGN KEY (BV) REFERENCES video(BV) ON DELETE CASCADE ON UPDATE RESTRICT,

    CONSTRAINT wmw_chk_1 CHECK (is_popular IN ('是', '否'))
);

-- 创建触发器，当向coin表插入新记录时触发(投币自动点赞)
CREATE TRIGGER after_coin_insert
AFTER INSERT ON coin
FOR EACH ROW
BEGIN
    -- 更新video表中的likes字段，将点赞数增加1
    UPDATE video
    SET likes = likes + 1
    WHERE BV = NEW.BV;
END;

-- 创建触发器，在插入投币记录时更新UP主的硬币数量
CREATE TRIGGER update_up_coins
AFTER INSERT ON coin
FOR EACH ROW
BEGIN
    -- 更新user表中的coin字段，增加投币数量的10%
    UPDATE user
    SET coin = coin + NEW.coinCount * 0.1
    WHERE UID = (SELECT UID FROM video WHERE BV = NEW.BV);
END;

-- 创建触发器，在插入点赞记录时更新UP主的获赞数
CREATE TRIGGER update_up主_likes
AFTER INSERT ON likes
FOR EACH ROW
BEGIN
    -- 更新user表中的likes字段，增加获赞数
    UPDATE user
    SET likes = likes + 1
    WHERE UID = NEW.UID;
END;

-- 创建触发器，在插入收藏记录时更新视频的收藏数
CREATE TRIGGER after_favorite_insert
AFTER INSERT ON favorite
FOR EACH ROW
BEGIN
    UPDATE video
    SET favorites = favorites + 1
    WHERE BV = NEW.BV;
END;

-- 创建触发器，在插入转发记录时更新视频的转发数
CREATE TRIGGER after_share_insert
AFTER INSERT ON shares
FOR EACH ROW
BEGIN
    UPDATE video
    SET shares = shares + 1
    WHERE BV = NEW.BV;
END;

-- 创建触发器，在插入视频记录时更新用户的投稿数
CREATE TRIGGER update_user_submissions
AFTER INSERT ON video
FOR EACH ROW
BEGIN
    UPDATE user
    SET submissions = submissions + 1
    WHERE UID = NEW.UID;
END;

-- 创建触发器，在更新视频播放数时更新用户的总播放数
CREATE TRIGGER update_user_views
AFTER UPDATE ON video
FOR EACH ROW
BEGIN
    IF NEW.plays != OLD.plays THEN
        UPDATE user
        SET view = view + (NEW.plays - OLD.plays)
        WHERE UID = NEW.UID;
    END IF;
END;

--------------------------------------------------------------------------------------------------
                                 --动态表--
--------------------------------------------------------------------------------------------------
-- 动态主表（dynamic）：存储用户发布的动态基础信息
CREATE TABLE `dynamic` (
    `dynamic_id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,  -- 动态ID（自增主键）
    `UID` CHAR(100) NOT NULL,                                -- 动态发布者UID（关联用户表）
    `dynamic_type` VARCHAR(20) NOT NULL,                     -- 动态类型：原创视频/转发视频/纯文字/评论动态
    `content` VARCHAR(500) NULL,                             -- 动态内容（转发时的附加评论/纯文字内容）
    `related_bv` CHAR(20) NULL,                              -- 关联视频BV（非视频类动态为空）
    `publish_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- 发布时间
    `like_count` INT UNSIGNED NOT NULL DEFAULT 0,            -- 动态点赞数
    `comment_count` INT UNSIGNED NOT NULL DEFAULT 0,         -- 动态评论数
    `share_count` INT UNSIGNED NOT NULL DEFAULT 0,           -- 动态转发数
    `is_deleted` TINYINT UNSIGNED NOT NULL DEFAULT 0,        -- 软删除标记：0=正常，1=删除
    -- 外键关联
    FOREIGN KEY (`UID`) REFERENCES `user`(`UID`)
        ON DELETE RESTRICT  -- 若用户被删除，其动态保留（B站逻辑）
        ON UPDATE RESTRICT,
    FOREIGN KEY (`related_bv`) REFERENCES `video`(`BV`)
        ON DELETE SET NULL  -- 若视频被删除，关联BV设为NULL
        ON UPDATE RESTRICT,
    -- 约束动态类型取值
    CONSTRAINT `dynamic_chk_type` CHECK (`dynamic_type` IN ('原创视频', '转发视频', '纯文字', '评论动态'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;  -- 支持 emoji

-- 动态点赞表（dynamic_likes）：记录用户对动态的点赞行为
CREATE TABLE `dynamic_likes` (
    `like_id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,     -- 点赞ID（自增主键）
    `liker_uid` CHAR(100) NOT NULL,                          -- 点赞用户UID
    `dynamic_id` BIGINT NOT NULL,                            -- 被点赞动态ID
    `like_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- 点赞时间
    `is_canceled` TINYINT UNSIGNED NOT NULL DEFAULT 0,       -- 取消点赞标记：0=有效，1=取消
    -- 外键关联
    FOREIGN KEY (`liker_uid`) REFERENCES `user`(`UID`)
        ON DELETE CASCADE  -- 若用户被删除，点赞记录删除
        ON UPDATE RESTRICT,
    FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`dynamic_id`)
        ON DELETE CASCADE  -- 若动态被删除，点赞记录删除
        ON UPDATE RESTRICT,
    -- 唯一约束：同一用户不能重复点赞同一动态
    UNIQUE KEY `uk_dynamic_likes_uid_did` (`liker_uid`, `dynamic_id`, `is_canceled`)
        COMMENT '防止同一用户重复点赞未取消的动态'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 动态评论表（dynamic_comments）：记录用户对动态的评论（支持楼中楼）
CREATE TABLE `dynamic_comments` (
    `comment_id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,  -- 评论ID（自增主键）
    `commenter_uid` CHAR(100) NOT NULL,                      -- 评论用户UID
    `dynamic_id` BIGINT NOT NULL,                            -- 被评论动态ID
    `parent_comment_id` BIGINT NULL,                         -- 父评论ID（楼中楼用，顶级评论为NULL）
    `comment_content` VARCHAR(500) NOT NULL,                 -- 评论内容
    `comment_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- 评论时间
    `like_count` INT UNSIGNED NOT NULL DEFAULT 0,            -- 评论点赞数
    `is_deleted` TINYINT UNSIGNED NOT NULL DEFAULT 0,        -- 软删除标记：0=正常，1=删除
    -- 外键关联
    FOREIGN KEY (`commenter_uid`) REFERENCES `user`(`UID`)
        ON DELETE CASCADE
        ON UPDATE RESTRICT,
    FOREIGN KEY (`dynamic_id`) REFERENCES `dynamic`(`dynamic_id`)
        ON DELETE CASCADE
        ON UPDATE RESTRICT,
    FOREIGN KEY (`parent_comment_id`) REFERENCES `dynamic_comments`(`comment_id`)
        ON DELETE CASCADE  -- 若父评论被删除，子评论保留（B站逻辑）
        ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 动态转发表（dynamic_shares）：记录用户对动态的转发行为
CREATE TABLE `dynamic_shares` (
    `share_id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,   -- 转发ID（自增主键）
    `sharer_uid` CHAR(100) NOT NULL,                         -- 转发用户UID
    `original_dynamic_id` BIGINT NOT NULL,                   -- 原动态ID
    `share_content` VARCHAR(500) NULL,                       -- 转发附加内容
    `share_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- 转发时间
    `is_deleted` TINYINT UNSIGNED NOT NULL DEFAULT 0,        -- 软删除标记：0=正常，1=删除
    -- 外键关联
    FOREIGN KEY (`sharer_uid`) REFERENCES `user`(`UID`)
        ON DELETE CASCADE
        ON UPDATE RESTRICT,
    FOREIGN KEY (`original_dynamic_id`) REFERENCES `dynamic`(`dynamic_id`)
        ON DELETE CASCADE  -- 若原动态被删除，转发记录删除
        ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 点赞时增加动态点赞数
CREATE TRIGGER `after_dynamic_like_insert`
AFTER INSERT ON `dynamic_likes`
FOR EACH ROW
BEGIN
    IF NEW.`is_canceled` = 0 THEN
        UPDATE `dynamic`
        SET `like_count` = `like_count` + 1
        WHERE `dynamic_id` = NEW.`dynamic_id`;
    END IF;
END;

-- 取消点赞时减少动态点赞数
CREATE TRIGGER `after_dynamic_like_update`
AFTER UPDATE ON `dynamic_likes`
FOR EACH ROW
BEGIN
    IF OLD.`is_canceled` = 0 AND NEW.`is_canceled` = 1 THEN
        UPDATE `dynamic`
        SET `like_count` = `like_count` - 1
        WHERE `dynamic_id` = NEW.`dynamic_id`;
    END IF;
END;

-- 动态评论触发：更新动态评论数
CREATE TRIGGER `after_dynamic_comment_insert`
AFTER INSERT ON `dynamic_comments`
FOR EACH ROW
BEGIN
    IF NEW.`is_deleted` = 0 THEN
        UPDATE `dynamic`
        SET `comment_count` = `comment_count` + 1
        WHERE `dynamic_id` = NEW.`dynamic_id`;
    END IF;
END;

-- 删除评论时减少动态评论数
CREATE TRIGGER `after_dynamic_comment_update`
AFTER UPDATE ON `dynamic_comments`
FOR EACH ROW
BEGIN
    IF OLD.`is_deleted` = 0 AND NEW.`is_deleted` = 1 THEN
        UPDATE `dynamic`
        SET `comment_count` = `comment_count` - 1
        WHERE `dynamic_id` = NEW.`dynamic_id`;
    END IF;
END;

-- 动态转发触发：更新动态转发数
CREATE TRIGGER `after_dynamic_share_insert`
AFTER INSERT ON `dynamic_shares`
FOR EACH ROW
BEGIN
    IF NEW.`is_deleted` = 0 THEN
        UPDATE `dynamic`
        SET `share_count` = `share_count` + 1
        WHERE `dynamic_id` = NEW.`original_dynamic_id`;
    END IF;
END;

-- 消息主表
CREATE TABLE `message` (
    `message_id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,  -- 消息ID（自增主键）
    `sender_uid` CHAR(100) NOT NULL,                          -- 发送者UID（系统通知用'SYSTEM'）
    `receiver_uid` CHAR(100) NOT NULL,                        -- 接收者UID
    `message_type` VARCHAR(20) NOT NULL,                      -- 消息类型：私信/系统通知/动态点赞/动态评论/转发提醒
    `content` VARCHAR(500) NOT NULL,                          -- 消息内容
    `related_type` VARCHAR(20) NULL,                          -- 关联类型（如'dynamic'/'comment'，非互动消息为NULL）
    `related_id` BIGINT NULL,                                 -- 关联ID（如动态ID/评论ID，非互动消息为NULL）
    `send_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- 发送时间
    `is_read` TINYINT UNSIGNED NOT NULL DEFAULT 0,            -- 已读状态：0=未读，1=已读
    `is_deleted` TINYINT UNSIGNED NOT NULL DEFAULT 0,         -- 软删除：0=正常，1=删除
    -- 外键关联（系统通知的sender_uid='SYSTEM'，需提前在user表插入系统用户）
    FOREIGN KEY (`sender_uid`) REFERENCES `user`(`UID`)
        ON DELETE RESTRICT  -- 发送者删除不影响消息记录
        ON UPDATE RESTRICT,
    FOREIGN KEY (`receiver_uid`) REFERENCES `user`(`UID`)
        ON DELETE CASCADE   -- 接收者删除，其所有消息也删除
        ON UPDATE RESTRICT,
    -- 约束消息类型取值
    CONSTRAINT `msg_chk_type` CHECK (`message_type` IN (
        '私信', '系统通知', '动态点赞', '动态评论', '转发提醒'
    )),
    -- 约束关联类型（仅互动消息需要）
    CONSTRAINT `msg_chk_related` CHECK (
        (`related_type` IS NULL AND `related_id` IS NULL) OR  -- 非互动消息：无关联
        (`related_type` IN ('dynamic', 'comment') AND `related_id` IS NOT NULL)  -- 互动消息：必须有关联
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;