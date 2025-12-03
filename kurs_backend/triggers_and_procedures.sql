-- ============================================================================
-- Триггеры и Процедуры для Баскетбольной Лиги
-- ============================================================================
-- Автор: Система управления баскетбольными соревнованиями
-- Дата: 2025-10-07
-- СУБД: PostgreSQL
-- ============================================================================

-- ============================================================================
-- ТРИГГЕР 1: Автоматическое создание статистики при создании игры
-- ============================================================================
-- Назначение: При создании новой игры автоматически создает записи статистики
--            для всех игроков обеих команд с нулевыми значениями
-- ============================================================================

-- Создание функции триггера
CREATE OR REPLACE FUNCTION after_game_insert()
RETURNS TRIGGER AS $$
BEGIN
    -- Создаем записи статистики для игроков первой команды
    INSERT INTO statistics (player_id, game_id, statistics_points, statistics_rebounds, 
                           statistics_assists, statistics_blocks, statistics_steals, statistics_fouls)
    SELECT p.player_id, NEW.game_id, 0, 0, 0, 0, 0, 0
    FROM player p
    WHERE p.team_id = NEW.team_id_one;
    
    -- Создаем записи статистики для игроков второй команды
    INSERT INTO statistics (player_id, game_id, statistics_points, statistics_rebounds, 
                           statistics_assists, statistics_blocks, statistics_steals, statistics_fouls)
    SELECT p.player_id, NEW.game_id, 0, 0, 0, 0, 0, 0
    FROM player p
    WHERE p.team_id = NEW.team_id_two;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Создание триггера
CREATE TRIGGER trigger_after_game_insert
AFTER INSERT ON game
FOR EACH ROW
EXECUTE FUNCTION after_game_insert();

-- Комментарии
COMMENT ON FUNCTION after_game_insert() IS 
'Автоматически создает записи статистики для игроков обеих команд при создании новой игры';

COMMENT ON TRIGGER trigger_after_game_insert ON game IS 
'Триггер срабатывает после вставки новой игры и создает начальные записи статистики';


-- ============================================================================
-- ТРИГГЕР 2: Проверка лимита игроков в команде
-- ============================================================================
-- Назначение: Проверяет, что в команде не более 8 игроков при добавлении нового
-- ============================================================================

-- Создание функции триггера
CREATE OR REPLACE FUNCTION check_team_player_limit()
RETURNS TRIGGER AS $$
BEGIN
  -- Проверяем количество игроков в команде
  IF (SELECT COUNT(*) FROM player WHERE team_id = NEW.team_id) >= 8 THEN
    RAISE EXCEPTION 'В команде не может быть более 8 игроков';
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Создание триггера
CREATE TRIGGER trg_check_team_player_limit
BEFORE INSERT ON player
FOR EACH ROW
EXECUTE FUNCTION check_team_player_limit();

-- Комментарии
COMMENT ON FUNCTION check_team_player_limit() IS 
'Проверяет ограничение на максимальное количество игроков в команде (8 игроков)';

COMMENT ON TRIGGER trg_check_team_player_limit ON player IS 
'Триггер проверяет лимит игроков перед добавлением нового игрока в команду';


-- ============================================================================
-- ПРОЦЕДУРА: Назначение судьи на игру
-- ============================================================================
-- Назначение: Назначает судью на игру с проверками существования и дубликатов
-- ============================================================================

CREATE OR REPLACE PROCEDURE assign_judge_to_game(
    p_game_id INTEGER,
    p_judge_id INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Проверка 1: Существует ли игра
    IF NOT EXISTS (SELECT 1 FROM game WHERE game_id = p_game_id) THEN
        RAISE EXCEPTION 'Игра с ID % не существует', p_game_id;
    END IF;

    -- Проверка 2: Существует ли судья
    IF NOT EXISTS (SELECT 1 FROM judge WHERE judge_id = p_judge_id) THEN
        RAISE EXCEPTION 'Судья с ID % не существует', p_judge_id;
    END IF;

    -- Проверка 3: Не назначен ли судья уже на эту игру
    IF EXISTS (SELECT 1 FROM judging WHERE judge_id = p_judge_id AND game_id = p_game_id) THEN
        RAISE EXCEPTION 'Судья с ID % уже назначен на игру с ID %', p_judge_id, p_game_id;
    END IF;

    -- Вставка записи о назначении судьи
    INSERT INTO judging (judge_id, game_id)
    VALUES (p_judge_id, p_game_id);

    -- Уведомление об успешном назначении
    RAISE NOTICE 'Судья с ID % успешно назначен на игру с ID %', p_judge_id, p_game_id;
END;
$$;

-- Комментарий
COMMENT ON PROCEDURE assign_judge_to_game(INTEGER, INTEGER) IS 
'Назначает судью на игру с проверками: существование игры, существование судьи, отсутствие дублирования';


-- ============================================================================
-- Скрипт проверки установки
-- ============================================================================

DO $$
BEGIN
    RAISE NOTICE '=======================================================';
    RAISE NOTICE 'Установка триггеров и процедур завершена успешно!';
    RAISE NOTICE '=======================================================';
    RAISE NOTICE 'Установлено:';
    RAISE NOTICE '1. Триггер: trigger_after_game_insert';
    RAISE NOTICE '2. Триггер: trg_check_team_player_limit';
    RAISE NOTICE '3. Процедура: assign_judge_to_game';
    RAISE NOTICE '=======================================================';
END $$;


-- ============================================================================
-- Примеры использования
-- ============================================================================

-- Пример 1: Создание игры (триггер создаст статистику автоматически)
/*
INSERT INTO game (team_id_one, team_id_two, stage_id, game_date_time_event, game_place_event, game_status)
VALUES (1, 2, 1, '2025-10-15', 'Москва, Спорткомплекс', false);

-- Проверка созданной статистики
SELECT s.*, p.player_full_name 
FROM statistics s
JOIN player p ON s.player_id = p.player_id
WHERE s.game_id = (SELECT MAX(game_id) FROM game);
*/

-- Пример 2: Попытка добавить 9-го игрока в команду (будет ошибка)
/*
-- Предположим, в команде 1 уже есть 8 игроков
INSERT INTO player (team_id, player_full_name, player_age, player_weight, 
                    player_gender, player_number_phone, player_date_of_birth, player_height)
VALUES (1, 'Тестовый Игрок', 25, 85, 'М', '+79991234567', '2000-01-01', 190);
-- Ошибка: В команде не может быть более 8 игроков
*/

-- Пример 3: Назначение судьи на игру через процедуру
/*
CALL assign_judge_to_game(1, 2);

-- Проверка назначения
SELECT j.*, jd.judge_full_name, g.game_date_time_event
FROM judging j
JOIN judge jd ON j.judge_id = jd.judge_id
JOIN game g ON j.game_id = g.game_id
WHERE j.game_id = 1;
*/


-- ============================================================================
-- Скрипт для удаления (если нужно)
-- ============================================================================
/*
-- Удаление триггеров
DROP TRIGGER IF EXISTS trigger_after_game_insert ON game;
DROP TRIGGER IF EXISTS trg_check_team_player_limit ON player;

-- Удаление функций
DROP FUNCTION IF EXISTS after_game_insert();
DROP FUNCTION IF EXISTS check_team_player_limit();

-- Удаление процедуры
DROP PROCEDURE IF EXISTS assign_judge_to_game(INTEGER, INTEGER);
*/

