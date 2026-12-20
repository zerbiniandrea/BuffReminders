local _, ns = ...
---@class BR
local BR = ns

-- The shell of a dialog whose body differs per open.

local Components = BR.Components

---@class OptionsDialogShell
local DialogShell = {}

-- A frame is never destroyed, so the shell builds on the first open and stays. The body is
-- replaced on each open and released on close.
-- Every component registers itself, and RefreshAll drops a holder only when its parent is nil.
-- So the caller must Track every holder of the body, or the holder refreshes after the close.
---@class DialogController
---@field holders Frame[] The holders that :Track registered for this open
---@field Open fun(self: DialogController, titleText?: string): Frame, BRPanel body, dialog
---@field Track fun<T>(self: DialogController, holder: T): T Returns the holder
---@field SetIcon fun(self: DialogController, texture: string|number)
---@field Close fun(self: DialogController)

---@class DialogConfig
---@field name string Global frame name
---@field width number
---@field height? number A caller that sizes per open can omit it
---@field level? number
---@field strata? string
---@field titleY? number Title offset from TOP
---@field icon? boolean Reserves a header icon, set per open with :SetIcon
---@field bodyInset? {x: number, y: number} TOPLEFT inset of the body, which otherwise fills the panel
---@field onTearDown? fun() Runs before the body is released, for per-open state that :Track does not cover

---@param config DialogConfig
---@return DialogController
function DialogShell.Create(config)
    local C = BR.Options.Constants
    local controller = { holders = {} }
    local dialog, titleFS, iconTex, body

    local function TearDown()
        BR.HideOptionsTooltip()
        if config.onTearDown then
            config.onTearDown()
        end
        for _, holder in ipairs(controller.holders) do
            Components.Unregister(holder)
        end
        wipe(controller.holders)
        if body then
            body:Hide()
            body:SetParent(nil)
            body = nil
            Components.PruneEditBoxes()
        end
    end

    local function Ensure()
        if dialog then
            return dialog
        end

        dialog = BR.CreatePanel(config.name, config.width, config.height or C.DIALOG_MIN_HEIGHT, {
            level = config.level or C.DIALOG_LEVEL,
            strata = config.strata,
            dialog = true,
        })
        -- CreateFrame returns a shown frame, and the body is built after this.
        dialog:Hide()

        if config.icon then
            iconTex = BR.CreateBuffIcon(dialog, C.DIALOG_ICON_SIZE)
            iconTex:SetPoint("TOPLEFT", (config.bodyInset and config.bodyInset.x) or C.DIALOG_MARGIN, -7)
        end

        titleFS = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        BR.ApplyTitleColor(titleFS)
        if iconTex then
            titleFS:SetPoint("LEFT", iconTex, "RIGHT", 8, 0)
        else
            titleFS:SetPoint("TOP", 0, config.titleY or C.DIALOG_TITLE_TOP)
        end

        BR.AddCloseButton(dialog)
        dialog:SetScript("OnHide", TearDown)

        return dialog
    end

    ---Discard the previous body and start a fresh one. Parent every widget of
    ---this open to the returned body, never to the dialog.
    function controller:Open(titleText)
        Ensure()
        -- Hide first: OnHide releases the previous body.
        dialog:Hide()
        TearDown()

        if titleText then
            titleFS:SetText(titleText)
        end

        body = CreateFrame("Frame", nil, dialog)
        local inset = config.bodyInset
        if inset then
            body:SetPoint("TOPLEFT", inset.x, -inset.y)
            body:SetSize(config.width - inset.x * 2, 1)
        else
            body:SetAllPoints()
        end
        return body, dialog
    end

    ---Register a component holder for release on close.
    function controller:Track(holder)
        controller.holders[#controller.holders + 1] = holder
        return holder
    end

    function controller:SetIcon(texture)
        if not iconTex then
            return
        end
        iconTex:SetTexture(texture)
    end

    function controller:Close()
        if dialog then
            dialog:Hide()
        end
    end

    return controller
end

BR.Options.DialogShell = DialogShell
