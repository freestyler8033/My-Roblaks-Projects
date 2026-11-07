function Funcs:AddColorPicker(Idx, Info)
    if self.Destroyed then return nil end

    Info = Library:Validate(Info, Templates.ColorPicker)

    local ParentObj = self
    local ToggleLabel = ParentObj.TextLabel

    local ColorPicker = {
        Connections = {},
        Destroyed = false,

        Value = Info.Default,

        Transparency = Info.Transparency or 0,
        Title = Info.Title,

        Callback = Info.Callback,
        Changed = Info.Changed,

        Type = "ColorPicker",
    }
    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = ColorPicker.Value:ToHSV()

    -- Создание квадратной кнопки-свотча (квадратик с текущим цветом)
    local Holder = New("TextButton", {
        BackgroundColor3 = ColorPicker.Value,
        Size = UDim2.fromOffset(18, 18),
        Text = "",
        Parent = ToggleLabel,
    })

    local HolderStroke = New("UIStroke", {
        Color = Library:GetSwatchBorder(ColorPicker.Value),
        Parent = Holder,
    })

    local ColorPickerCorner = New("UICorner", {
        TopLeftRadius = UDim.new(0, Library.CornerRadius / 2),
        TopRightRadius = UDim.new(0, Library.CornerRadius / 2),
        BottomRightRadius = UDim.new(0, Library.CornerRadius / 2),
        BottomLeftRadius = UDim.new(0, Library.CornerRadius / 2),
        Parent = Holder,
    }); table.insert(Library.SpecificCorners, ColorPickerCorner)

    -- Текстура в шахматку для отображения прозрачности
    local HolderTransparency = New("ImageLabel", {
        Image = CustomImageManager.GetAsset("TransparencyTexture"),
        ImageTransparency = (1 - ColorPicker.Transparency),
        ScaleType = Enum.ScaleType.Tile,
        Position = UDim2.new(0, -1, 0, -1),
        Size = UDim2.new(1, 2, 1, 2),
        TileSize = UDim2.fromOffset(9, 9),
        Parent = Holder,
    })

    table.insert(
        Library.Corners,
        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius / 2),
            Parent = HolderTransparency,
        })
    )

    local MapSize = Library.IsMobile and 140 or 200
    local BarWidth = 16
    local MenuWidth = MapSize + BarWidth + 6 + 12
    if Info.Transparency then
        MenuWidth += BarWidth + 6
    end

    -- Создание самого контекстного меню (выпадашки), где будет палитра
    local ColorMenu
    local FooterCorner
    ColorMenu = Library:AddContextMenu(
        Holder,
        UDim2.fromOffset(MenuWidth, 0),
        function()
            return { 0.5, Holder.AbsoluteSize.Y + 1.5 }
        end,
        1, function(Active: boolean)
            local Half = UDim.new(0, Library.CornerRadius / 2)
            local Zero = UDim.new(0, 0)

            ColorPickerCorner.TopLeftRadius = Half
            ColorPickerCorner.TopRightRadius = Half
            ColorPickerCorner.BottomRightRadius = Active and Zero or Half
            ColorPickerCorner.BottomLeftRadius = Active and Zero or Half

            local MenuCorner = ColorMenu and ColorMenu.Corner
            if MenuCorner then
                MenuCorner.TopLeftRadius = Zero
                MenuCorner.TopRightRadius = Half
                MenuCorner.BottomRightRadius = Half
                MenuCorner.BottomLeftRadius = Half
            end

            if FooterCorner then
                FooterCorner.TopLeftRadius = Zero
                FooterCorner.TopRightRadius = Zero
                FooterCorner.BottomLeftRadius = Half
                FooterCorner.BottomRightRadius = Half
            end
        end, false, "no_top_left")
    ColorMenu.List.Padding = UDim.new(0, 0)
    ColorPicker.ColorMenu = ColorMenu

    local ContentHolder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = ColorMenu.Menu,
    })
    New("UIListLayout", {
        Padding = UDim.new(0, 8),
        Parent = ContentHolder,
    })
    New("UIPadding", {
        PaddingBottom = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 6),
        PaddingRight = UDim.new(0, 6),
        PaddingTop = UDim.new(0, 6),
        Parent = ContentHolder,
    })

    -- ... (Здесь идет создание ползунков Hue, Sat/Vib, прозрачности и полей ввода Hex/RGB) ...
    -- (Код очень длинный, включает в себя создание: SatVipMap, HueSelector, TransparencySelector, 
    -- HueBox, RgbBox, кнопок Copy/Paste и логики их работы)

    -- Функция обновления цветов
    function ColorPicker:Display()
        if Library.Unloaded then
            return
        end

        ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)

        SatVipMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
        if TransparencyColor then
            TransparencyColor.BackgroundColor3 = ColorPicker.Value
        end

        SatVibCursor.Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib)
        HueCursor.Position = UDim2.fromScale(0.5, ColorPicker.Hue)
        if TransparencyCursor then
            TransparencyCursor.Position = UDim2.fromScale(0.5, ColorPicker.Transparency)
        end

        HueBox.Text = "#" .. ColorPicker.Value:ToHex()
        RgbBox.Text = table.concat({
            math.floor(ColorPicker.Value.R * 255),
            math.floor(ColorPicker.Value.G * 255),
            math.floor(ColorPicker.Value.B * 255),
        }, ", ")

        RefreshFooterInfo()
    end

    -- ... (Дальше идут функции SetValue, SetValueRGB, Update и обработчики кликов) ...

    return self
end