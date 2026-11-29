workspace "ПО банкомата" "Модель C4 для ПР3. Вариант 1, ПО банкомата" {

    model {
        client = person "Клиент" "Снимает наличные, смотрит остаток, переводит средства"
        cashier = person "Инкассатор" "Загружает кассеты, изымает выручку, закрывает смену"
        monitor = person "Оператор мониторинга" "Следит за состоянием банкомата и кассет"

        host = softwareSystem "Хост-система банка" "Авторизует операции, ведёт счета и стоп-листы, принимает офлайн-пакет" "External"
        nms = softwareSystem "Система мониторинга банка" "Принимает телеметрию и события инкассации" "External"

        atm = softwareSystem "ПО банкомата" "Обслуживает клиента по карте и PIN и работает офлайн при обрыве связи" {

            ui = container "Клиентский интерфейс" "Экраны операций, пинпад" "Java 21, JavaFX"
            console = container "Служебная консоль" "Инкассация, сверка, акт" "Java 21, JavaFX"

            core = container "Ядро (ATM Core)" "Сеансы, операции, лимиты, офлайн-логика" "Java 21, модульный монолит" {
                session = component "SessionManager" "Сеанс, список операций" "Java"
                auth = component "CardAuthService" "Карта, PIN, стоп-лист, счётчик PIN" "Java"
                ops = component "OperationService" "Создание и ведение операции" "Java"
                limits = component "LimitPolicy" "Лимиты и доступный остаток" "Java"
                dispense = component "DispenseCoordinator" "Подбор, выдача, возврат банкнот" "Java"
                offline = component "OfflineModeManager" "Офлайн-режим и очередь" "Java"
                collection = component "CollectionService" "Инкассация и сверка" "Java"
                journal = component "JournalRepository" "Журнал сеансов и операций" "Java"
            }

            xfs = container "Драйверный слой устройств" "Кардридер, пинпад, диспенсер, сейф" "Java 21, J/XFS"
            gw = container "Шлюз к хосту банка" "ISO 8583: авторизация, подтверждение, отмена" "Java 21, jPOS"
            worker = container "Воркер офлайн-очереди" "Досылка накопленных операций" "Java 21, планировщик"
            db = container "Локальная БД" "Стоп-лист, журнал, очередь" "SQLite (WAL)" "Database"
            agent = container "Агент телеметрии" "Состояние кассет и устройств" "Java 21, SNMP и HTTPS"
        }

        client -> ui "Снимает наличные, смотрит остаток" "экран и пинпад"
        cashier -> console "Инкассирует и сверяет кассеты" "служебный вход"
        monitor -> nms "Разбирает инциденты" "веб-интерфейс"

        ui -> core "Вызывает операции клиента" "in-process API"
        console -> core "Вызывает операции инкассации" "in-process API"
        core -> xfs "Управляет устройствами" "J/XFS"
        core -> db "Читает и пишет журнал и очередь" "JDBC"
        core -> gw "Авторизует и подтверждает" "in-process API"
        gw -> host "ISO 8583 обмен" "ISO 8583/TLS"
        worker -> db "Забирает офлайн-очередь" "JDBC"
        worker -> gw "Отправляет пакет" "in-process API"
        core -> agent "Публикует события состояния" "in-process API"
        agent -> nms "Отправляет телеметрию" "HTTPS"

        ui -> session "Открывает сеанс" "in-process"
        session -> auth "Проверяет карту и PIN" "in-process"
        session -> ops "Создаёт операцию" "in-process"
        ops -> limits "Спрашивает лимиты" "in-process"
        ops -> dispense "Просит выдать банкноты" "in-process"
        ops -> offline "Уходит в офлайн" "in-process"
        ops -> gw "Запрашивает авторизацию" "in-process"
        dispense -> xfs "Кассеты и выдача" "J/XFS"
        collection -> xfs "Сейф и датчики" "J/XFS"
        auth -> db "Стоп-лист и счётчики PIN" "JDBC"
        journal -> db "Пишет журнал" "JDBC"
        offline -> db "Ведёт очередь" "JDBC"
    }

    views {
        systemContext atm {
            include *
            autolayout lr
        }

        container atm {
            include *
            autolayout lr
        }

        component core {
            include *
            autolayout lr
        }

        dynamic atm {
            client -> ui "Вставляет карту и вводит PIN"
            ui -> core "Открывает сеанс"
            core -> xfs "Читает карту"
            core -> db "Сверяет стоп-лист"
            ui -> core "Выбирает «Снять наличные», 5 000"
            core -> gw "Запрашивает авторизацию"
            gw -> host "ISO 8583, таймаут 3 с"
            gw -> core "Код 00"
            core -> xfs "Проверяет кассеты и выдаёт банкноты"
            core -> ui "Заберите деньги и карту"
            core -> db "Фиксирует операцию «Завершена»"
            core -> gw "Подтверждает операцию"
        }

        styles {
            element "Person" {
                shape Person
                background #08427b
                color #ffffff
            }
            element "Software System" {
                background #1168bd
                color #ffffff
            }
            element "External" {
                background #999999
                color #ffffff
            }
            element "Container" {
                background #438dd5
                color #ffffff
            }
            element "Database" {
                shape Cylinder
            }
        }
    }
}
