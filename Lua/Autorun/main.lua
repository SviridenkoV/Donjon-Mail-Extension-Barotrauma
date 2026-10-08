GolubPochta = {}

function GolubPochta_Test()
    
    local count = 0
    
    for _, item in pairs(Item.ItemList) do
        
        if item.Prefab.Identifier == "golub_pochta" then
            
            count = count + 1
            
           
            print(
                "[GolubPochta] Стол: "
                .. tostring(item.Name)
                .. " | ID: "
                .. tostring(item.ID)
            )
            
            local memoryCount = 0
            
            for component in item.Components do
                
                if tostring(component):find("MemoryComponent") then
                    
                    memoryCount = memoryCount + 1
                    
                    print(
                        "[GolubPochta] MemoryComponent #"
                        .. tostring(memoryCount)
                        .. " | Value: "
                        .. tostring(component.Value)
                    )
                    
                end
                
            end
            
            print(
                "[GolubPochta] Всего MemoryComponent: "
                .. tostring(memoryCount)
            )
            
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


function GolubPochta.SendEnvelope(effect, deltaTime, item, targets, worldPosition, element)

    if not item then
        return
    end

    -- Получаем MemoryComponent'ы отправителя
    local senderAddress = nil
    local targetAddress = nil
    local memoryCount = 0

    for component in item.Components do

        if tostring(component):find("MemoryComponent") then

            memoryCount = memoryCount + 1

            if memoryCount == 1 then
                senderAddress = tostring(component.Value)
            elseif memoryCount == 2 then
                targetAddress = tostring(component.Value)
            end

        end

    end

    if not senderAddress or senderAddress == "" then
 
        return
    end

    if not targetAddress or targetAddress == "" then

        return
    end

    -- Ищем стол с нужным адресом
    for _, otherItem in pairs(Item.ItemList) do

        if otherItem.Prefab.Identifier == "golub_pochta" then

            -- Не проверяем сам стол
            if otherItem ~= item then

                local otherMemoryCount = 0
                local otherAddress = nil

                for component in otherItem.Components do

                    if tostring(component):find("MemoryComponent") then

                        otherMemoryCount = otherMemoryCount + 1

                        -- Первый MemoryComponent = адрес этого стола
                        if otherMemoryCount == 1 then
                            otherAddress = tostring(component.Value)
                            break
                        end

                    end

                end

                

                if otherAddress == targetAddress then

                    -- Получаем инвентарь стола-отправителя
                    local senderInventory = item.OwnInventory

                    if not senderInventory then
                        print("[GolubPochta] У стола-отправителя нет инвентаря!")
                        print("========================================")
                        return
                    end

                    -- Получаем конверт из первого слота
                    local envelope = senderInventory.GetItemAt(0)

                    if not envelope then
                        print("[GolubPochta] В столе-отправителе нет конверта!")
                        print("========================================")
                        return
                    end
 

                    -- Вынимаем конверт из инвентаря и возвращаем его в мир
                    envelope.Drop(nil, true, false)

                    -- Берём готовую физическую координату стола-получателя
                    local targetPosition = otherItem.SimPosition

                   

                    -- Телепортируем конверт к столу
                    
                    envelope.SetTransform(
                        targetPosition,
                        envelope.Rotation
                    )

                    

                    local soundPrefab =
                        ItemPrefab.GetItemPrefab("golub_pochta_sound")

                    if not soundPrefab then

                    else

                        Entity.Spawner.AddItemToSpawnQueue(
                            soundPrefab,
                            otherItem.WorldPosition,
                            nil,
                            1,
                            nil,
                            false
                        )


                        -- Ждём, пока предмет реально появится в Item.ItemList
                        Timer.Wait(
                            function()

                                local soundItem = nil

                                for _, spawnedItem in pairs(Item.ItemList) do

                                    if spawnedItem.Prefab.Identifier == "golub_pochta_sound" then

                                        local distance =
                                            Vector2.Distance(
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

                                    return

                                end


                                -- Удаляем через 18 секунд
                                Timer.Wait(
                                    function()

                                        if soundItem ~= nil
                                            and not soundItem.Removed then

                                            soundItem.Remove()

                                        end

                                    end,
                                    18000
                                )

                            end,
                            100
                        )

                    end
                    

                    return
                end

            end

        end

    end

end


Hook.Add(
    "GolubPochta.SendEnvelope.xmlhook",
    "GolubPochta.SendEnvelope",
    GolubPochta.SendEnvelope
)

