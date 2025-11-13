-- ==========================================================
-- 功能层（DQL / DML / 事务 / 视图 / 存储过程 / 函数）
-- 模拟 B 站真实高频功能，按“用户-视频-互动-动态-消息”五大模块组织
-- 具有增 删 改 查 + 高级特性（事务/视图/子查询/存储过程）等功能
-- ===========================================================
USE minibili;
----------------------------------------------------------------------------------------------
                                 --1. 用户模块
----------------------------------------------------------------------------------------------

-- 1. 用户模块
-- 注册（增）
INSERT INTO user(UID,uname,level,coin,gender,following,follower,submissions,collection,likes,view,signature,VIP)
VALUES ('20251101','小萌新',1,20.00,'女',0,0,0,0,0,0,'新人报道','非大会员');
SELECT *
FROM user;

-- 修改资料（改）
UPDATE user SET signature = '代码改变世界', VIP = '大会员' WHERE UID = '20251101';
SELECT *
FROM user
WHERE UID = '20251101';

-- 注销（删）
DELETE FROM user WHERE UID = '20251101';
SELECT *
FROM user;

-- 个人主页数据（子查询+视图）
CREATE OR REPLACE VIEW v_user_home AS
SELECT u.*,
       (SELECT COUNT(*) FROM video v WHERE v.UID = u.UID)                                   AS 视频数量,
       (SELECT SUM(plays) FROM video v WHERE v.UID = u.UID)                                 AS 总播放量,
       (SELECT COUNT(*) FROM dynamic d WHERE d.UID = u.UID AND d.is_deleted = 0)            AS 动态数量,
       (SELECT COUNT(*) FROM message m WHERE m.receiver_uid = u.UID AND m.is_read = 0)      AS 未读消息数
FROM user u;

SELECT * FROM v_user_home WHERE UID = '19577966';

----------------------------------------------------------------------------------------------
                                 --2. 视频模块
----------------------------------------------------------------------------------------------

-- 投稿（事务）
START TRANSACTION;
INSERT INTO video(BV,title,plays,danmus,likes,coins,favorites,shares,UID,categoryid,duration,description,is_popular,no_reprint)
VALUES ('BV22222299AV','MySQL索引底层图解',0,0,0,0,0,0,'274243532',5,900,'B+树与哈希索引对比','否','否');
--ROLLBACK; 撤销事务
COMMIT; 

--查看用户投稿数量
SELECT COUNT(*) FROM video WHERE UID = '274243532';


-- 删除稿件（删）
DELETE FROM video WHERE BV = 'BV22222299AV';
--查看用户投稿数量
SELECT COUNT(*) FROM video WHERE UID = '274243532';

--  发送弹幕（增）
INSERT INTO danmu(BV,danmuContent,danmuTime,danmuColor,danmuSize,danmuType,danmuPosition,danmuOpacity,danmuSpeed)
VALUES ('BV1Px411M7NT','EVA太好看辣！','00:05:00','#FF0000',30,'滚动','50',100,'适中');

SELECT * FROM danmu WHERE BV = 'BV1Px411M7NT';

--视频播放量排序(索引)
CREATE INDEX idx_video_plays ON video(plays);
SELECT * FROM video 
ORDER BY plays 
DESC LIMIT 10;


--创建用户-视频评分视图
CREATE VIEW Scores AS
SELECT 
    u.UID AS user_id,
    v.BV AS item_id,
    (COALESCE(l.like_count, 0) * 1 + 
     COALESCE(f.fav_count, 0) * 2) AS behaviorScore 
FROM user u
CROSS JOIN video v
LEFT JOIN (SELECT likerUID, BV, COUNT(*) AS like_count FROM likes GROUP BY likerUID, BV) l 
    ON u.UID = l.likerUID AND v.BV = l.BV
LEFT JOIN (SELECT UID, BV, COUNT(*) AS fav_count FROM favorite GROUP BY UID, BV) f 
    ON u.UID = f.UID AND v.BV = f.BV
WHERE l.like_count > 0 OR f.fav_count > 0;

--物品相似度矩阵计算
CREATE TABLE item_similarity AS
SELECT 
    i1.item_id AS item_i,
    i2.item_id AS item_j,
    COUNT(i1.user_id) AS cooccurrence_count,
    COUNT(i1.user_id) / SQRT(COUNT(DISTINCT i1.user_id) * COUNT(DISTINCT i2.user_id)) AS cosine_similarity
FROM Scores i1
JOIN Scores i2 ON i1.user_id = i2.user_id
WHERE i1.item_id != i2.item_id
GROUP BY i1.item_id, i2.item_id
ORDER BY i1.item_id, cosine_similarity DESC;


--个性化推荐生成
CREATE PROCEDURE GenerateItemCFRecommendations(
    IN target_user VARCHAR(100),
    IN top_n INT
)
BEGIN
    DECLARE user_behavior_count INT;
    SELECT COUNT(*) INTO user_behavior_count 
    FROM Scores WHERE user_id = target_user;

    IF user_behavior_count < 2 THEN  -- 冷启动阈值
        -- 热门推荐：基于播放量和点赞数计算热度
        SELECT v.BV AS item_id, 
               v.title AS video_title,
               (v.plays * 0.5 + v.likes * 0.5) AS hot_score
        FROM video v
        WHERE v.BV NOT IN (
            SELECT item_id FROM Scores WHERE user_id = target_user
        )
        ORDER BY hot_score DESC
        LIMIT top_n;
    ELSE
        -- ItemCF推荐：加权相似度求和
        SELECT sim.item_j AS item_id,
               v.title AS video_title,  
               SUM(uis.behaviorScore * sim.cosine_similarity) AS recommendation_score
        FROM Scores uis
        JOIN item_similarity sim ON uis.item_id = sim.item_i
        JOIN video v ON sim.item_j = v.BV  
        WHERE uis.user_id = target_user
          AND sim.item_j NOT IN (
            SELECT item_id FROM Scores WHERE user_id = target_user
          )
        GROUP BY sim.item_j, v.title  -- 按BV和标题分组
        ORDER BY recommendation_score DESC
        LIMIT top_n;
    END IF;
END;

-- 查看所有用户的行为评分
SELECT * FROM Scores
ORDER BY user_id, behaviorScore DESC 
LIMIT 10;

-- 查看特定用户的行为历史
SELECT uis.user_id, u.uname, v.BV, v.title, uis.behaviorScore
FROM Scores uis
JOIN user u ON uis.user_id = u.UID
JOIN video v ON uis.item_id = v.BV
WHERE uis.user_id = '274243532'
ORDER BY uis.behaviorScore DESC;


-- 为新用户生成热门推荐
CALL GenerateItemCFRecommendations('20251101', 10);

-- 为有行为历史的用户生成个性化推荐
CALL GenerateItemCFRecommendations('390045701', 10);







----------------------------------------------------------------------------------------------
                                 --3. 动态、互动、消息
----------------------------------------------------------------------------------------------
/* 动态模块索引 */
CREATE INDEX idx_dynamic_uid_time   ON dynamic(UID, publish_time DESC);
CREATE INDEX idx_dynamic_type       ON dynamic(dynamic_type);
CREATE INDEX idx_dynamic_bv         ON dynamic(related_bv);
CREATE INDEX idx_dynamic_like_did   ON dynamic_likes(dynamic_id, is_canceled);
CREATE INDEX idx_dynamic_cmt_did    ON dynamic_comments(dynamic_id, parent_comment_id, is_deleted);
CREATE INDEX idx_dynamic_share_oid  ON dynamic_shares(original_dynamic_id, is_deleted);

/* 消息模块索引 */
CREATE INDEX idx_msg_receiver_type ON message(receiver_uid, message_type, is_read, is_deleted);
CREATE INDEX idx_msg_send_time     ON message(send_time DESC);
CREATE INDEX idx_msg_related       ON message(related_type, related_id);



-- 动态模块：增删改查（存储过程 + 事务）
-- 动态卡片视图
CREATE OR REPLACE VIEW v_dynamic_card AS
SELECT d.dynamic_id,
       d.UID,
       u.uname,
       u.VIP,
       d.dynamic_type,
       d.content,
       d.related_bv,
       v.title AS video_title,
       d.publish_time,
       d.like_count,
       d.comment_count,
       d.share_count,
       d.is_deleted
FROM dynamic d
JOIN `user` u ON d.UID = u.UID
LEFT JOIN video v ON d.related_bv = v.BV;

-- 未读消息视图
CREATE OR REPLACE VIEW v_unread_msg AS
SELECT message_id,
       sender_uid,
       receiver_uid,
       message_type,
       content,
       related_type,
       related_id,
       send_time
FROM message
WHERE is_read = 0 AND is_deleted = 0;


-- 发图文 / 视频动态（事务）
CREATE PROCEDURE sp_dynamic_insert(
    IN p_uid CHAR(100),
    IN p_type ENUM('原创视频','转发视频','纯文字','评论动态'),
    IN p_content VARCHAR(500),
    IN p_bv CHAR(20)   -- 可为 NULL
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '发布动态失败';
    END;

    START TRANSACTION;

    INSERT INTO dynamic(UID, dynamic_type, content, related_bv)
    VALUES (p_uid, p_type, p_content, p_bv);

    COMMIT;
END

-- 软删动态
CREATE PROCEDURE sp_dynamic_delete(IN p_did BIGINT, IN p_uid CHAR(100))
BEGIN
    UPDATE dynamic
    SET is_deleted = 1
    WHERE dynamic_id = p_did AND UID = p_uid;
END

-- 点赞 / 取消点赞（事务 + 触发器自动更新 like_count）
CREATE PROCEDURE sp_dynamic_like_toggle(
    IN p_liker CHAR(100),
    IN p_did   BIGINT
)
BEGIN
    DECLARE v_cnt INT;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_cnt
    FROM dynamic_likes
    WHERE liker_uid = p_liker AND dynamic_id = p_did AND is_canceled = 0;

    IF v_cnt = 0 THEN
        INSERT INTO dynamic_likes(liker_uid, dynamic_id, is_canceled)
        VALUES (p_liker, p_did, 0)
        ON DUPLICATE KEY UPDATE is_canceled = 0;
    ELSE
        UPDATE dynamic_likes
        SET is_canceled = 1
        WHERE liker_uid = p_liker AND dynamic_id = p_did;
    END IF;

    COMMIT;
END

-- 评论（楼中楼）
CREATE PROCEDURE sp_dynamic_comment_insert(
    IN p_uid CHAR(100),
    IN p_did BIGINT,
    IN p_parent BIGINT,
    IN p_txt VARCHAR(500)
)
BEGIN
    INSERT INTO dynamic_comments(commenter_uid, dynamic_id, parent_comment_id, comment_content)
    VALUES (p_uid, p_did, p_parent, p_txt);
END

-- 转发（带内容）
CREATE PROCEDURE sp_dynamic_share(
    IN p_sharer CHAR(100),
    IN p_did    BIGINT,
    IN p_txt    VARCHAR(500)
)
BEGIN
    INSERT INTO dynamic_shares(sharer_uid, original_dynamic_id, share_content)
    VALUES (p_sharer, p_did, p_txt);
END


-- 消息模块：增删改查
-- 发私信（事务）
CREATE PROCEDURE sp_msg_private(
    IN p_from CHAR(100),
    IN p_to   CHAR(100),
    IN p_txt  VARCHAR(500)
)
BEGIN
    INSERT INTO message(sender_uid, receiver_uid, message_type, content)
    VALUES (p_from, p_to, '私信', p_txt);
END

-- 发“@”提醒（可扩展为批量）
CREATE PROCEDURE sp_msg_at(
    IN p_from CHAR(100),
    IN p_to   CHAR(100),
    IN p_did  BIGINT,
    IN p_txt  VARCHAR(500)
)
BEGIN
    INSERT INTO message(sender_uid, receiver_uid, message_type, content, related_type, related_id)
    VALUES (p_from, p_to, '动态评论', p_txt, 'dynamic', p_did);
END

-- 读消息（标记已读 + 返回内容，事务）
CREATE PROCEDURE sp_msg_read(IN p_mid BIGINT, IN p_uid CHAR(100))
BEGIN
    START TRANSACTION;

    UPDATE message
    SET is_read = 1
    WHERE message_id = p_mid AND receiver_uid = p_uid;

    SELECT * FROM message WHERE message_id = p_mid;

    COMMIT;
END

-- 一键清空已读私信（可扩展）
CREATE PROCEDURE sp_msg_clean_read(IN p_uid CHAR(100))
BEGIN
    UPDATE message
    SET is_deleted = 1
    WHERE receiver_uid = p_uid AND is_read = 1 AND message_type = '私信';
END

--------------------------------------------------------------------------------------------------------------
-- 验证功能
-- 发一条 纯文字动态
CALL sp_dynamic_insert('UID001', '纯文字', '今天学习 MySQL 视图与事务～', NULL);

-- 验证
SELECT * FROM v_dynamic_card WHERE UID='UID001' ORDER BY dynamic_id DESC LIMIT 1;


-- 先拿到刚才的自增ID（示例假设返回 101，请按实际替换）
SET @did := (SELECT MAX(dynamic_id) FROM dynamic WHERE UID='UID001');

CALL sp_dynamic_like_toggle('UID002', @did);

-- 验证点赞数 +1
SELECT like_count FROM dynamic WHERE dynamic_id=@did;
SELECT * FROM dynamic_likes WHERE dynamic_id=@did AND is_canceled=0;

-- 给这条动态 点赞
-- 评论 这条动态（楼中楼）
CALL sp_dynamic_comment_insert('UID003', @did, NULL, '感谢分享！');

-- 验证评论数 +1
SELECT comment_count FROM dynamic WHERE dynamic_id=@did;
SELECT * FROM dynamic_comments WHERE dynamic_id=@did;



-- 转发 这条动态并写附言
CALL sp_dynamic_share('UID004', @did, '已转发，马克学习！');

-- 验证转发数 +1
SELECT share_count FROM dynamic WHERE dynamic_id=@did;
SELECT * FROM dynamic_shares WHERE original_dynamic_id=@did;


-- 发一条 私信（动态私信功能在这里）
CALL sp_msg_private('UID001', 'UID010', '大佬，求推荐索引书籍！');

-- 验证消息表
SELECT * FROM v_unread_msg WHERE receiver_uid='UID010';



-- 对方 读私信（标记已读并返回内容）
-- 拿到刚才的消息ID（假设 201，请按实际替换）
SET @mid := (SELECT MAX(message_id) FROM message WHERE receiver_uid='UID010');

CALL sp_msg_read(@mid, 'UID010');

-- 验证已读
SELECT is_read FROM message WHERE message_id=@mid;



-- 动态卡片
SELECT * FROM v_dynamic_card WHERE dynamic_id=@did;

-- 未读消息（此时 UID010 的这条私信已读，不再出现）
SELECT * FROM v_unread_msg WHERE receiver_uid='UID010';
