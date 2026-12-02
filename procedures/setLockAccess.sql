DROP PROCEDURE IF EXISTS setLockAccess;
-- CREATE DEFINER=`testuser`@`%` PROCEDURE `setLockAccess`(
CREATE DEFINER = 'superuser'@'%' PROCEDURE `setLockAccess`(
    IN 	lockId 			INT UNSIGNED,			-- id замка
	IN 	cardId			BIGINT UNSIGNED,		-- id карты пользователя
	IN	grantAccess		BOOL,					-- TRUE: назначить, FALSE: отозвать
	OUT errCode			INT						-- Код ошибки, 0 успешно, таблица ниже
)
BEGIN

    /*
    Назначает или отзывает пользователю с cardId доступ к замку с lockId
    */

	/* 
	ERR CODE:
	При любом ERR CODE кроме 0 права доступа не изменяются. Внимательно следи за цифрами кодов, они не подряд!

	0 	- NO_ERROR					(нет ошибок, успешное выполнение)
	1 	- USER_NOT_FOUND 			(пользователя с таким cardId не найдено в базе)
	8	- LOCK_NOT_FOUND			(замка с таким lockId не найдено в базе)
	9 	- ACCESS_ALREADY_GRANTED  	(этот пользователь итак имеет доступ к этому замку)
	10 	- ACCESS_ALREADY_REVOKED  	(этот пользователь итак не имеет доступа к этому замку)
	*/

	-- Код +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

	-- Начальные значения
	SET errCode = 0;

	-- Проверка допустимости grantAccess
	IF grantAccess IS NULL OR grantAccess NOT IN (0, 1) THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'grantAccess должен быть TRUE (1) или FALSE (0)';

	-- Проверка существования пользователя
	ELSEIF NOT EXISTS (
		SELECT 1
		FROM main
		WHERE main.card_id = cardId
	) THEN
		SET errCode = 1;

	-- Проверка существования замка
	ELSEIF NOT EXISTS (
		SELECT 1
		FROM locks
		WHERE locks.lock_id = lockId
	) THEN
		SET errCode = 8;

	-- Назначение доступа
	ELSEIF grantAccess = TRUE THEN
		BEGIN
			-- Повторная пара (lock_id, card_id) запрещена PRIMARY KEY
			-- Преобразовать ошибку дубликата MySQL в код ошибки процедуры "доступ уже назначен"
			DECLARE CONTINUE HANDLER FOR 1062
				SET errCode = 9;

			INSERT INTO lock_access (lock_id, card_id)
			VALUES (lockId, cardId);
		END;

	-- Отзыв доступа
	ELSE
		DELETE FROM lock_access
		WHERE lock_access.lock_id = lockId
			AND lock_access.card_id = cardId;

		-- Если ничего не удалено, доступ уже отсутствовал - вернуть код ошибки процедуры
		IF ROW_COUNT() = 0 THEN
			SET errCode = 10;
		END IF;
		
	END IF;

END;

-- Восстановить права пользователей вызывать процедуру так как после DROP PROCEDURE права сбрасываются
GRANT EXECUTE ON PROCEDURE cyberwall.setLockAccess
TO 'master'@'%';