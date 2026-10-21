
GolubPochta = {}

-- Получаем название почты из SignalCheckComponent.targetsignal.
function GolubPochta.GetStationName(item)
    if not item then
        return nil
    end

    for component in item.Components do
        if tostring(component):find("SignalCheckComponent") then
            local value = component.TargetSignal

            if value == nil then
                return nil
            end

            value = tostring(value)

            if value ~= "" then
                return value
            end
        end
    end

    return nil
end


-- Получаем адрес назначения из единственного MemoryComponent.
function GolubPochta.GetTargetAddress(item)
    if not item then
        return nil
    end

    for component in item.Components do
        if tostring(component):find("MemoryComponent") then
            local value = component.Value

            if value == nil then
                return nil
            end

            value = tostring(value)
            value = value:match("^%s*(.-)%s*$")

            if value ~= "" then
                return value
            end
        end
    end

    return nil
end


-- Проверка всех почтовых столов.
function GolubPochta_Test()
    local count = 0

    for _, item in pairs(Item.ItemList) do
        if item.Prefab.Identifier == "golub_pochta" then
            count = count + 1

            print("[GolubPochta] Стол: " .. tostring(item.Name))
            print("[GolubPochta] ID: " .. tostring(item.ID))
            print("[GolubPochta] Название почты: " ..
                tostring(GolubPochta.GetStationName(item)))
            print("[GolubPochta] Адрес назначения: " ..
                tostring(GolubPochta.GetTargetAddress(item)))
            print("========================================")
        end
    end

    print("[GolubPochta] Всего столов: " .. tostring(count))
end


Game.AddCommand(
    "golub_test",
    "Проверить все столы голубиной почты",
    function(args)
        GolubPochta_Test()
    end
)


function GolubPochta.SendEnvelope(
    effect,
    deltaTime,
    item,
    targets,
    worldPosition,
    element
)
    if not item or item.Removed then
        return
    end

    -- Название текущего почтового стола.
    local senderAddress = GolubPochta.GetStationName(item)

    -- Куда нужно отправить письмо.
    local targetAddress = GolubPochta.GetTargetAddress(item)

    if not senderAddress or senderAddress == "" then
        print("[GolubPochta] Не задано название почты в targetsignal!")
        return
    end

    if not targetAddress or targetAddress == "" then
        print("[GolubPochta] Не задан адрес назначения в MemoryComponent!")
        return
    end

    -- Ищем стол, название которого совпадает с адресом назначения.
    for _, otherItem in pairs(Item.ItemList) do
        if otherItem.Prefab.Identifier == "golub_pochta"
            and otherItem ~= item
            and not otherItem.Removed then

            local otherAddress = GolubPochta.GetStationName(otherItem)

            if otherAddress == targetAddress then
                local senderInventory = item.OwnInventory

                if not senderInventory then
                    print("[GolubPochta] У стола-отправителя нет инвентаря!")
                    return
                end

                -- Берём конверт из первого слота.
                local envelope = senderInventory.GetItemAt(0)

                if not envelope then
                    print("[GolubPochta] В столе-отправителе нет конверта!")
                    return
                end

                -- Вынимаем конверт из инвентаря.
                envelope.Drop(nil, true, false)

                if otherItem.Removed or envelope.Removed then
                    print("[GolubPochta] Стол или конверт удалён!")
                    return
                end

                -- Перемещаем конверт к получателю.
                envelope.SetTransform(
                    otherItem.SimPosition,
                    envelope.Rotation
                )

                print(
                    "[GolubPochta] Письмо отправлено: "
                    .. senderAddress
                    .. " -> "
                    .. targetAddress
                )

                -- Создаём звуковой предмет у почты-получателя.
                local soundPrefab =
                    ItemPrefab.GetItemPrefab("golub_pochta_sound")

                if not soundPrefab then
                    print("[GolubPochta] Не найден golub_pochta_sound!")
                    return
                end

                Entity.Spawner.AddItemToSpawnQueue(
                    soundPrefab,
                    otherItem.WorldPosition,
                    nil,
                    1,
                    nil,
                    false
                )

                -- Ищем созданный звуковой предмет.
                Timer.Wait(function()
                    if otherItem.Removed then
                        return
                    end

                    local soundItem = nil

                    for _, spawnedItem in pairs(Item.ItemList) do
                        if spawnedItem.Prefab.Identifier
                            == "golub_pochta_sound"
                            and not spawnedItem.Removed then

                            local distance = Vector2.Distance(
                                spawnedItem.WorldPosition,
                                otherItem.WorldPosition
                            )

                            if distance < 100 then
                                soundItem = spawnedItem
                                break
                            end
                        end
                    end

                    if not soundItem then
                        print("[GolubPochta] Звуковой предмет не найден.")
                        return
                    end

                    -- Удаляем звуковой предмет через 18 секунд.
                    Timer.Wait(function()
                        if soundItem and not soundItem.Removed then
                            soundItem.Remove()
                        end
                    end, 18000)
                end, 100)

                return
            end
        end
    end

    print(
        "[GolubPochta] Не найден стол назначения: "
        .. targetAddress
    )
end


Hook.Add(
    "GolubPochta.SendEnvelope.xmlhook",
    "GolubPochta.SendEnvelope",
    GolubPochta.SendEnvelope
)



-- ============================================================
-- Голубиная почта
-- Список почтовых столов для игроков рядом с почтовым столом
-- ============================================================

GolubPochta = GolubPochta or {}

GolubPochta.NEARBY_RADIUS = 1000

-- ============================================================
-- Получение названия почтового стола
-- SignalCheckComponent.TargetSignal
-- ============================================================

function GolubPochta.GetStationName(item)
    if not item or not item.Components then
        return nil
    end

    for component in item.Components do
        if tostring(component):find("SignalCheckComponent") then
            local name = component.TargetSignal

            if name and tostring(name) ~= "" then
                return tostring(name)
            end
        end
    end

    return nil
end

-- ============================================================
-- Получение адреса назначения
-- MemoryComponent.Value
-- ============================================================

function GolubPochta.GetTargetAddress(item)
    if not item or not item.Components then
        return nil
    end

    for component in item.Components do
        if tostring(component):find("MemoryComponent") then
            local address = component.Value

            if address then
                address = tostring(address)
                address = address:match("^%s*(.-)%s*$")

                if address ~= "" then
                    return address
                end
            end
        end
    end

    return nil
end

-- ============================================================
-- Получение всех зарегистрированных почтовых столов
-- ============================================================

function GolubPochta.GetStationList()
    local stations = {}

    for item in Item.ItemList do
        if item and item.Prefab and item.Prefab.Identifier then
            if tostring(item.Prefab.Identifier) == "golub_pochta" then
                local name = GolubPochta.GetStationName(item)

                if name and name ~= "" then
                    table.insert(stations, name)
                end
            end
        end
    end

    table.sort(stations, function(a, b)
        return string.lower(a) < string.lower(b)
    end)

    return stations
end

-- ============================================================
-- Формирование текста списка
-- ============================================================

function GolubPochta.BuildStationList()
    local stations = GolubPochta.GetStationList()

    if #stations == 0 then
        return "Сейчас нет зарегистрированных почтовых столов."
    end

    local lines = {
        "Доступные почтовые столы:"
    }

    for i, name in ipairs(stations) do
        table.insert(
            lines,
            tostring(i) .. ". " .. tostring(name)
        )
    end

    return table.concat(lines, "\n")
end

-- ============================================================
-- Проверка расстояния между персонажем и столом
-- ============================================================

function GolubPochta.IsCharacterNearby(character, item)
    if not character or not item then
        return false
    end

    local ok, nearby = pcall(function()
        local characterPosition = character.WorldPosition
        local itemPosition = item.WorldPosition

        if not characterPosition or not itemPosition then
            return false
        end

        local dx = characterPosition.X - itemPosition.X
        local dy = characterPosition.Y - itemPosition.Y

        local distanceSquared = dx * dx + dy * dy

        return distanceSquared <=
            GolubPochta.NEARBY_RADIUS * GolubPochta.NEARBY_RADIUS
    end)

    if not ok then
        print(
            "[GolubPochta] Ошибка проверки расстояния: "
            .. tostring(nearby)
        )
        return false
    end

    return nearby == true
end

-- ============================================================
-- Отправка сообщения ближайшим игрокам
-- Выполняется на сервере
-- ============================================================


function GolubPochta.SendStationListNearby(item)
    if not SERVER or not item then return end

    local ok, text = pcall(function()
        return GolubPochta.BuildStationList()
    end)

    if not ok then
        print("[GolubPochta] Ошибка формирования списка: " .. tostring(text))
        text = "Не удалось получить список почтовых столов."
    end

    local sentCount = 0

    for _, client in pairs(Client.ClientList) do
        local character = client.Character

        if character and GolubPochta.IsCharacterNearby(character, item) then
            local sent, err = pcall(function()
                local chatMessage = ChatMessage.Create(
                    "",
                    "[Голубиная почта] " .. tostring(text),
                    ChatMessageType.Default,
                    nil,
                    nil
                )

                Game.SendDirectChatMessage(chatMessage, client)
            end)

            if sent then
                sentCount = sentCount + 1
            else
                print(
                    "[GolubPochta] Ошибка отправки игроку "
                    .. tostring(client.Name) .. ": " .. tostring(err)
                )
            end
        end
    end

    print(
        "[GolubPochta] Список отправлен. Получателей: "
        .. tostring(sentCount)
    )
end


-- ============================================================
-- XML-кнопка «Список почты»
-- ============================================================

function GolubPochta.ListStations(
    effect,
    deltaTime,
    item,
    targets,
    worldPosition,
    element
)
    print("[GolubPochta] Нажата кнопка списка.")

    if not item then
        print("[GolubPochta] Хук не получил предмет.")
        return
    end

    if not Game.IsMultiplayer then
        local ok, text = pcall(function()
            return GolubPochta.BuildStationList()
        end)

        if not ok then
            print(
                "[GolubPochta] Ошибка списка: "
                .. tostring(text)
            )
            return
        end

        print("[Голубиная почта] " .. tostring(text))

        if CLIENT then
            Chat.AddMessage(
                "[Голубиная почта] " .. tostring(text),
                ChatMessageType.Console
            )
        end

        return
    end

    if SERVER then
        GolubPochta.SendStationListNearby(item)
    end
end

Hook.Add(
    "GolubPochta.ListStations.xmlhook",
    "GolubPochta.ListStations",
    GolubPochta.ListStations
)

-- ============================================================
-- Отладочная команда: golub_test
-- ============================================================

function GolubPochta.Test()
    print("[GolubPochta] ===== Почтовые столы =====")

    local count = 0

    for item in Item.ItemList do
        if item and item.Prefab and item.Prefab.Identifier then
            if tostring(item.Prefab.Identifier) == "golub_pochta" then
                count = count + 1

                print(
                    "[GolubPochta] Стол #" .. tostring(count)
                    .. " | ID: " .. tostring(item.ID)
                    .. " | Название: "
                    .. tostring(GolubPochta.GetStationName(item))
                    .. " | Адрес назначения: "
                    .. tostring(GolubPochta.GetTargetAddress(item))
                )
            end
        end
    end

    print("[GolubPochta] Всего столов: " .. tostring(count))
    print("[GolubPochta] =========================")
end

Game.AddCommand(
    "golub_test",
    "Показать зарегистрированные почтовые столы",
    function()
        GolubPochta.Test()
    end
)

print("[GolubPochta] Lua загружен.")
