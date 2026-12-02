DROP PROCEDURE IF EXISTS checkLockAccess;
CREATE DEFINER = 'superuser'@'%' PROCEDURE `checkLockAccess`(
    IN 	lockId 		INT UNSIGNED,			-- id замка
	IN 	cardId			BIGINT UNSIGNED			-- id карты пользователя
)
BEGIN

    /*
    Проверяет наличие прав доступа к замку
	Возвращает через SELECT _accessGranted и затем _errCode
    */

	/* 
	ERR CODE:
	При любом ERR CODE кроме 0 _accessGranted = FALSE
	0 	- NO_ERROR				(нет ошибок, успешное выполнение)
	1 	- USER_NOT_FOUND 		(пользователя с таким cardId не найдено в базе)
	8	- LOCK_NOT_FOUND		(замка с таким lockId не найдено в базе)
	*/

	-- Объявления ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

	DECLARE _accessGranted BOOL DEFAULT FALSE;	-- TRUE если пользователь имеет права доступа к замку
	DECLARE _errCode	INT DEFAULT 0;			-- Код ошибки, 0 успешно, таблица выше

	-- Код +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

	-- Проверка существования пользователя
	IF NOT EXISTS (
		SELECT 1
		FROM main
		WHERE main.card_id = cardId
	) THEN
		-- Пользователь не найден
		SET _errCode = 1;

	-- Проверка существования замка
	ELSEIF NOT EXISTS (
		SELECT 1
		FROM locks
		WHERE locks.lock_id = lockId
	) THEN
		-- Замок не найден
		SET _errCode = 8;

	-- Проверка прав доступа
	ELSE
		SET _accessGranted = EXISTS (
			SELECT 1
			FROM lock_access
			WHERE lock_access.lock_id = lockId
				AND lock_access.card_id = cardId
		);
	END IF;

	-- Вернуть наличие права доступа и код ошибки
	SELECT _accessGranted AS accessGranted, _errCode AS code;

END;

-- Восстановить права пользователей вызывать процедуру так как после DROP PROCEDURE права сбрасываются
GRANT EXECUTE ON PROCEDURE cyberwall.checkLockAccess
TO 'master'@'%', 'lock'@'%';