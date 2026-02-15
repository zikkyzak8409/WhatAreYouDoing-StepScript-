--[[ ItemBox for item manipulation ]]

--!strict

local Signal = require( script.Parent.Signal )
local PlayerService = game:GetService('Players')
type Signal = Signal.Signal

local Box = {}
Box.__index = Box

export type ItemBox = {
	Changed : Signal,
	
	LeftClicked : ( self : ItemBox ) -> (),
	RightClicked : ( self : ItemBox ) -> (),
	Update : ( self : ItemBox ) -> (),
	Hide : ( self : ItemBox ) -> (),
	Show : ( self : ItemBox ) -> (),
	Reconnect : ( self : ItemBox ) -> (),
	Disconnect : ( self : ItemBox ) -> (),
	Equip : ( self : ItemBox ) -> (),
	Dequip : ( self : ItemBox ) -> (),
	Togglequip : ( self : ItemBox ) -> (),
	
	Cursor : ItemBox,
	
	AuthCheck : ( ( self : ItemBox, NewItem : {} ) -> boolean? ) ?,
	
	TriggerButton : TextButton,
	ImageObject : ImageLabel | ImageButton?,
	TextObject : TextButton | TextLabel?,
	QuantityObject : TextButton | TextLabel?,
	ItemMetadata : { [number] : {
		ID : any,
		Name : string,
		Stack : number,
		ImageID : string,
		Weight : number?,
		Equippable : boolean?,
		Tool : Tool,
		
		Data : {
			[string] : any
		}
	} },
	
	Connections : { [number] : RBXScriptConnection }
}

local function IsEquipped( self : ItemBox ) : ( boolean, Humanoid? )
	local Player = PlayerService.LocalPlayer
	if not Player then return false, nil end
	local Character = Player.Character
	if not Character then return false, nil end
	local Humanoid = Character:FindFirstChildOfClass('Humanoid')
	if not Humanoid then return false, nil end

	for _, ItemData in self.ItemMetadata do
		local Tool = ItemData.Tool
		if not Tool then continue end
		if Tool.Parent == Character then
			return true, Humanoid --Already equipped
		end
	end
	
	return false, Humanoid
end

--[[ 

Cursor: empty, Box : empty = nothing
Cursor: item, Box : empty = box gains whole cursor
Cursor: empty, Box : item = cursor gains whole box
Cursor: item, Box : item = box gains whole of cursor (up to stack) if item is same, else switch items

]]
Box.LeftClicked = function( self : ItemBox )
	
	local Cursor = self.Cursor
	if not Cursor then warn(`Cursor was not set, but inventory use attempted`) return end
	
	local CursorItemMetadata = Cursor.ItemMetadata
	local ItemMetadata = self.ItemMetadata

	if #CursorItemMetadata == 0 and #ItemMetadata == 0 then return end --Nothing
	
	if #CursorItemMetadata > 0 and #ItemMetadata == 0 then --Whole cursor to box
		
		if self.AuthCheck and not self.AuthCheck( self, CursorItemMetadata[1] ) then
			return --No auth
		end
		
		
		for i = 1 , #CursorItemMetadata do
			local ItemData = CursorItemMetadata[1]
			table.insert( ItemMetadata, ItemData )
			table.remove( CursorItemMetadata, 1 )
		end
		
		self.Cursor:Hide()
		self.Cursor:Update()
		
		return self:Update()
	end
	
	if #CursorItemMetadata == 0 and #ItemMetadata > 0 then --Whole box to cursor
		
		for i = 1 , #ItemMetadata do
			local ItemData = ItemMetadata[1]
			table.insert( CursorItemMetadata, ItemData )
			table.remove( ItemMetadata, 1 )
		end
		
		self.Cursor:Update()
		self.Cursor:Show()
		
		return self:Update()
	end
	
	if #CursorItemMetadata > 0 and #ItemMetadata > 0 then --Stack or Switch
		
		if self.AuthCheck and not self.AuthCheck( self, CursorItemMetadata[1] ) then
			return --No auth
		end
		
		if ItemMetadata[1].Name ~= CursorItemMetadata[1].Name then --Switch
			
			local CursorItemData = CursorItemMetadata
			local ItemData = ItemMetadata

			self.Cursor.ItemMetadata = ItemData
			self.ItemMetadata = CursorItemData
			
			self.Cursor:Update()
			
			return self:Update()
		end
		
		--Stack to limit
		local Stack = ItemMetadata[1].Stack
		local CursorQuantity = #CursorItemMetadata
		
		if Stack >= #ItemMetadata + CursorQuantity then --Under limit
			
			local AllowedToTransfer = math.min( Stack - #ItemMetadata, CursorQuantity )
			
			for i = 1, AllowedToTransfer do
				local ItemData = CursorItemMetadata[1]
				table.insert( ItemMetadata, ItemData )
				table.remove( CursorItemMetadata, 1 )
			end
			
			self.Cursor:Update()
			self.Cursor:Hide()
			
			return self:Update()
		end
		
		if Stack < #ItemMetadata + CursorQuantity then --Stack to limit
			
			local AllowedToTransfer = math.min( Stack - #ItemMetadata, CursorQuantity )
			for i = 1, AllowedToTransfer do
				local ItemData = CursorItemMetadata[1]
				table.insert( ItemMetadata, ItemData )
				table.remove( CursorItemMetadata, 1 )
			end
			
			self.Cursor:Update()
			
			return self:Update()
		end
		
		return
	end
	
end

--[[ 

Cursor: empty, Box : empty = nothing
Cursor: item, Box : empty = box gains 1/2 of cursor
Cursor: empty, Box : item = cursor gains 1/2 of box
Cursor: item, Box : item = box gains 1/2 of cursor if item is same, else nothing

]]
Box.RightClicked = function( self : ItemBox )
	
	local Cursor = self.Cursor
	if not Cursor then warn(`Cursor was not set, but inventory use attempted`) return end
	
	local CursorItemMetadata = Cursor.ItemMetadata
	local ItemMetadata = self.ItemMetadata
	
	if #CursorItemMetadata == 0 and #ItemMetadata == 0 then return end --Nothing
	
	if #CursorItemMetadata > 0 and #ItemMetadata == 0 then --1 to box
		
		if self.AuthCheck and not self.AuthCheck( self, CursorItemMetadata[1] ) then
			return --No auth
		end
		
		local HalfCursor = 1 -- single item
		
		for i = 1, HalfCursor do
			local ItemData = CursorItemMetadata[1]
			table.insert( ItemMetadata, ItemData )
			table.remove( CursorItemMetadata, 1 )
		end
		
		self.Cursor:Update()
		
		if #self.Cursor.ItemMetadata == 0 then
			self.Cursor:Hide()
		end
		
		return self:Update()
	end
	
	if #CursorItemMetadata == 0 and #ItemMetadata > 0 then --half to cursor
		local HalfItem = math.floor(#ItemMetadata / 2 )
		if HalfItem == 0 then HalfItem = 1 end --Single item

		for i = 1, HalfItem do
			local ItemData = ItemMetadata[1]
			table.insert( CursorItemMetadata, ItemData )
			table.remove( ItemMetadata, 1 )
		end
		
		self.Cursor:Update()
		if #self.Cursor.ItemMetadata == 0 then
			self.Cursor:Hide()
		else
			self.Cursor:Show()
		end

		return self:Update()
	end
	
	if #CursorItemMetadata > 0 and #ItemMetadata > 0 then --1 to box if same
		if ItemMetadata[1].ID ~= CursorItemMetadata[1].ID then return end
		
		if self.AuthCheck and not self.AuthCheck( self, CursorItemMetadata[1] ) then
			return --No auth
		end
		
		local HalfCursor = 1
		
		local AllowedToTransfer = math.min( ItemMetadata[1].Stack - HalfCursor, HalfCursor)

		for i = 1, AllowedToTransfer do
			local ItemData = CursorItemMetadata[1]
			table.insert( ItemMetadata, ItemData )
			table.remove( CursorItemMetadata, 1 )
		end
		
		self.Cursor:Update()
		if #self.Cursor.ItemMetadata == 0 then
			self.Cursor:Hide()
		else
			self.Cursor:Show()
		end

		return self:Update()
	end
	
end

--Cleanly disconnect functionality
Box.Disconnect = function( self : ItemBox )
	for _, Connection in self.Connections do
		Connection:Disconnect()
	end
	self.Connections = {}
	return
end

--Cleanly reconnect functionality
Box.Reconnect = function( self : ItemBox )
	
	local TriggerButton = self.TriggerButton
	if #self.Connections > 0 then return end --Already connected
	
	table.insert( self.Connections, TriggerButton.MouseButton1Click:Connect(function()
		if not self.Cursor then return end
		
		self:LeftClicked()
		
	end) )
	
	table.insert( self.Connections, TriggerButton.MouseButton2Click:Connect(function()
		if not self.Cursor then return end
		
		self:RightClicked()
		
	end) )
	return
end

--Update Visuals
Box.Update = function( self : ItemBox ) : ()
	
	local ItemMetadata = self.ItemMetadata
	local ImageObject = self.ImageObject
	local TextObject = self.TextObject
	local QuantityObject = self.QuantityObject
	
	if #ItemMetadata == 0 then
		
		if ImageObject then
			ImageObject.Image = ''
			ImageObject.Visible = false
		end
		if TextObject then TextObject.Text = '' end
		if QuantityObject then QuantityObject.Text = '' end
		
		return
	end
	
	if ImageObject then 
		ImageObject.Image = ItemMetadata[1].ImageID or ''
		ImageObject.Visible = true
	end
	if TextObject then TextObject.Text = ItemMetadata[1].Name or '' end
	if QuantityObject then QuantityObject.Text = 'x'..#ItemMetadata or '' end
	
	return
end

--Hide box
Box.Hide = function( self : ItemBox )
	local Frame = self.TriggerButton.Parent :: Frame
	Frame.Visible = false
end

--Show box
Box.Show = function( self : ItemBox )
	local Frame = self.TriggerButton.Parent :: Frame
	Frame.Visible = true
end

Box.Equip = function( self : ItemBox )
	
	if not self.ItemMetadata[1] then return end
	
	--[[ Check if is equipped first ]]
	local IsEquipped, Humanoid = IsEquipped( self )
	if IsEquipped then return end
	if Humanoid == nil then return end
	
	Humanoid:UnequipTools()
	Humanoid:EquipTool( self.ItemMetadata[1].Tool )
	
end

Box.Dequip = function( self : ItemBox )
	
	--[[ Check if is equipped first ]]
	local IsEquipped, Humanoid = IsEquipped( self )
	if not IsEquipped then return end
	if Humanoid == nil then return end

	Humanoid:UnequipTools()
	
end

Box.Togglequip = function( self : ItemBox )
	
	local IsEquipped, Humanoid = IsEquipped( self )
	if Humanoid == nil then return end
	if IsEquipped then
		Humanoid:UnequipTools()
		return
	end
	
	Humanoid:UnequipTools()
	
	if not self.ItemMetadata[1] then return end
	Humanoid:EquipTool( self.ItemMetadata[1].Tool )
	
end

--[[ 

Construct a new item box, cursor can be set after setup and/or changed later.
CursorObject is an ItemBox using the same constructor BUT is preferably inactive.

]]
return function( 
	
	TriggerButton : TextButton, 
	ImageObject : ImageLabel | ImageButton?,
	TextObject : TextButton | TextLabel?, 
	QuantityObject : TextLabel?,
	
	--Cursor Metatable
	CursorObject : ItemBox?,
	
	ItemMetadata : { [number] : { 
		
		Name : string,
		Stack : number,
		ImageID : string,
		Weight : number?,
		Equippable : boolean?,
		Tool : Tool,

		Data : {
			[string] : any
		}
	} }?
	
) : ItemBox
	
	--Set up metatable
	
	local self = setmetatable( { 
		
		Cursor = CursorObject,
		
		ItemMetadata = ItemMetadata or {},
		Connections = {},
		
		TriggerButton = TriggerButton,
		ImageObject = ImageObject,
		TextObject = TextObject,
		QuantityObject = QuantityObject,
		
		AuthCheck = nil,
		
		Changed = Signal.new() --When item is manipulated within box
		
	}, Box ) :: ItemBox
	
	--Set up connections
	
	self:Reconnect()
	
	return self :: ItemBox
end
