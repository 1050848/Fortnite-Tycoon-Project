using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Creates the player's on-screen cash message.
CashMessage<localizes>(Cash:int, Income:int, RebirthCount:int, Multiplier:int, RebirthRequirement:int):message =
    "Cash: ${Cash}\nIncome: ${Income} per collection\nRebirths: {RebirthCount} | Mult: {Multiplier}x\nNext Rebirth: ${RebirthRequirement}"

# Stores each player's individual tycoon data.
tycoon_player_data := class<final><persistable>:
    Cash:int = 100
    Income:int = 10
    UpgradeCost:int = 50
    RebirthCount:int = 0
    Multiplier:int = 1
    RebirthRequirement:int = 500

var TycoonPlayerData:weak_map(player, tycoon_player_data) = map{}

tycoon_manager := class(creative_device):
    
    @editable
    CollectButton:button_device = button_device{}
    
    @editable
    UpgradeButton:button_device = button_device{}

    @editable
    RebirthButton:button_device = button_device{}
    
    @editable
    PassiveIncomeAmount:int = 5
    
    @editable
    PassiveIncomeInterval:float = 5.0

    @editable
    AreaUnlockButton:button_device = button_device{}

    @editable
    AreaUnlockCost:int = 250

    @editable
    AreaRequiredRebirths:int = 1

    @editable
    AreaProps:[]creative_prop = array{}
    
    var CashDisplays:[player]text_block = map{}
    var UnlockedPlayers:[player]logic = map{}

    # Initializes buttons, players, and passive income.
    OnBegin<override>()<suspends>:void=
        CollectButton.InteractedWithEvent.Subscribe(CollectCash)
        UpgradeButton.InteractedWithEvent.Subscribe(BuyUpgrade)
        RebirthButton.InteractedWithEvent.Subscribe(TriggerRebirth)
        AreaUnlockButton.InteractedWithEvent.Subscribe(UnlockArea)
        
        for (Player : GetPlayspace().GetPlayers()):
            InitializePlayer(Player)
        
        GetPlayspace().PlayerAddedEvent().Subscribe(InitializePlayer)
        
        spawn{PassiveIncomeLoop()}

        for (Prop : AreaProps):
            Prop.Hide()
    
    # Initializes player data and creates their cash display.
    InitializePlayer(Player:player):void=
        if (ExistingData := TycoonPlayerData[Player]):
            Print("Player data loaded.")
        else:
            if (set TycoonPlayerData[Player] = tycoon_player_data{}):
                Print("New player initialized.")

       if (PlayerUI := GetPlayerUI[Player]):
            if (Data := TycoonPlayerData[Player]):
                CashText := text_block{
                    DefaultText := CashMessage(Data.Cash, Data.Income, Data.RebirthCount, Data.Multiplier, Data.RebirthRequirement)
                }

                PlayerUI.AddWidget(CashText)

                if (set CashDisplays[Player] = CashText):
                    Print("Cash display created.")
    
    # Refreshes the player's on-screen currency.
    UpdateCashDisplay(Player:player, Data:tycoon_player_data):void=
        if (CashText := CashDisplays[Player]):
            CashText.SetText(CashMessage(Data.Cash, Data.Income, Data.RebirthCount, Data.Multiplier, Data.RebirthRequirement))

    # Handles manual cash collection.
    CollectCash(Agent:agent):void=
        if (Player := player[Agent]):
            if (Data := TycoonPlayerData[Player]):
                Payout := Data.Income * Data.Multiplier
                NewData := tycoon_player_data{
                    Cash := Data.Cash + Payout
                    Income := Data.Income
                    UpgradeCost := Data.UpgradeCost
                    RebirthCount := Data.RebirthCount
                    Multiplier := Data.Multiplier
                    RebirthRequirement := Data.RebirthRequirement
                }

                if (set TycoonPlayerData[Player] = NewData):
                    UpdateCashDisplay(Player, NewData)
                    Print("Cash collected!")
    
    # Handles income upgrades and deducts their cost.              
    BuyUpgrade(Agent:agent):void=
        if (Player := player[Agent]):
            if (Data := TycoonPlayerData[Player]):
                if (Data.Cash >= Data.UpgradeCost):
                    NewData := tycoon_player_data{
                        Cash := Data.Cash - Data.UpgradeCost
                        Income := Data.Income + 25
                        UpgradeCost := Data.UpgradeCost + 50
                        RebirthCount := Data.RebirthCount
                        Multiplier := Data.Multiplier
                        RebirthRequirement := Data.RebirthRequirement
                    }

                    if (set TycoonPlayerData[Player] = NewData):
                        UpdateCashDisplay(Player, NewData)
                        Print("Upgrade purchased!")
                else:
                    Print("Not enough cash!")
    
    # Runs the passive income timer.
    PassiveIncomeLoop()<suspends>:void=
        loop:
            Sleep(PassiveIncomeInterval)

            for (Player : GetPlayspace().GetPlayers()):
                GrantPassiveIncome(Player)
    
    # Adds passive income to the player's balance.
    GrantPassiveIncome(Player:player):void=
        if (Data := TycoonPlayerData[Player]):
            Payout := PassiveIncomeAmount * Data.Multiplier
            NewData := tycoon_player_data{
                Cash := Data.Cash + Payout
                Income := Data.Income
                UpgradeCost := Data.UpgradeCost
                RebirthCount := Data.RebirthCount
                Multiplier := Data.Multiplier
                RebirthRequirement := Data.RebirthRequirement
            }

            if (set TycoonPlayerData[Player] = NewData):
                UpdateCashDisplay(Player, NewData)
    
    # Triggers a rebirth to reset the player's cash, income, and upgrade cost.
    TriggerRebirth(Agent:agent):void=
         if (Player := player[Agent]):
            if (Data := TycoonPlayerData[Player]):
                if (Data.Cash >= Data.RebirthRequirement):
                    NewRebirthCount := Data.RebirthCount + 1
                    NewMultiplier := Data.Multiplier + 1
                    NewRebirthRequirement := Data.RebirthRequirement * 2
                    NewData := tycoon_player_data{
                        Cash := 100
                        Income := 10
                        UpgradeCost := 50
                        RebirthCount := NewRebirthCount
                        Multiplier := NewMultiplier
                        RebirthRequirement := NewRebirthRequirement
                    }

                    if (set TycoonPlayerData[Player] = NewData):
                        UpdateCashDisplay(Player, NewData)
                        Print("Rebirth Completed!")
                else:
                    Print("Not enough cash to rebrith!")
    
     # Unlocks area when the player's have cash to purchase it
     UnlockArea(Agent:agent):void=
        if (Player := player[Agent]):
            if (UnlockedPlayers[Player]?):
                Print("Area already unlocked!")
                return

            if (Data := TycoonPlayerData[Player]):
                if (Data.RebirthCount < AreaRequiredRebirths):
                    Print("Not enough rebirths to unlock this area!")
                    return
            
                if (Data.Cash >= AreaUnlockCost):
                    NewData := tycoon_player_data{
                        Cash := Data.Cash - AreaUnlockCost
                        Income := Data.Income
                        UpgradeCost := Data.UpgradeCost
                        RebirthCount := Data.RebirthCount
                        Multiplier := Data.Multiplier
                        RebirthRequirement := Data.RebirthRequirement
                    }

                    if (set TycoonPlayerData[Player] = NewData):
                        if (set UnlockedPlayers[Player] = true):
                            for (Prop : AreaProps):
                                Prop.Show()
                            AreaUnlockButton.Disable()
                            UpdateCashDisplay(Player, NewData)
                            Print("New area unlocked!")
                else:
                    Print("Not enough cash to unlock this area!")

