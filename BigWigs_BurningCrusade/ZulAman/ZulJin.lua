--------------------------------------------------------------------------------
-- Module Declaration
--
-- 3.3.5: written for Sirus from DBM Sirus (DBM-ZulAman/Zul'jin.lua), draft by tools/dbm2bw
-- Stages by health (81/61/41/20%) and by the yells, like DBM. Not ported: the Flame Pillar target (DBM UNIT_TARGET,
-- not registered by DBM).

local mod, CL = BigWigs:NewBoss("Zul'jin", 568, 191)
if not mod then return end
mod:RegisterEnableMob(23863)
mod:SetEncounterID(1194)

--------------------------------------------------------------------------------
-- Locals
--

local bleedTargets = {}
local prevClawRage, prevPillar = 0, 0

--------------------------------------------------------------------------------
-- Localization
--

local L = mod:SetDefaultLocale({
	engage_trigger = "У нас вечно хотят что-то отнять. Теперь мы вернем себе все. Любой, кто встанет у нас на пути, захлебнется в собственной крови! Империя Амани возрождается...ради мщения. И начнем мы...с вас!", -- DBM: no English text
	stage2_trigger = "Got me some new tricks... like me brudda bear....",
	stage3_trigger = "Dere be no hidin' from da eagle!",
	stage4_trigger = "Let me introduce you to me new bruddas: fang and claw!",
	stage5_trigger = "Ya don' have to look to da sky to see da dragonhawk!",
	bear_trigger = "Сейчас-сейчас. Выучил вот пару новых фокусов... вместе с братишкой-медведем.", -- DBM: no English text
	lynx_trigger = "Знакомьтесь, мои новые братишки: клык и коготь!", -- DBM: no English text
	-- 3.3.5: the stage yells on Sirus (the fight logs of the user, 23.11 and 30.11.2026): neither the stage nor the
	-- bear/lynx texts of DBM come, so the stage bars never started
	bear_yell = "Несколько новых трюков от брата медведя!",
	hawk_yell = "Вам никуда не спрятаться от орла!",
	lynx_yell = "Познакомьтесь с моими новыми братьями: клык и коготь!",
	dragon_yell = "Не нужно смотреть в небо, чтобы увидеть дракондора!",

	-- DBM: no English texts
	bear = "медведя",
	hawk = "орла",
	lynx = "рыси",
	dragon = "драконодора",
	stage_soon = "Скоро фаза %s",
})

--------------------------------------------------------------------------------
-- Initialization
--

local throwMarker = mod:AddMarkerOption(true, "player", 7, 43093, 7)
function mod:GetOptions()
	return {
		"stages",
		"berserk",
		17207, -- Whirlwind
		43093, -- Grievous Throw
		throwMarker,
		43095, -- Creeping Paralysis
		43153, -- Lynx Rush
		43150, -- Claw Rage
		43215, -- Flame Breath
		43213, -- Flame Whirl
		43216, -- Flame Pillar
	}
end

function mod:OnBossEnable()
	self:Log("SPELL_AURA_APPLIED", "GrievousThrow", 43093)
	self:Log("SPELL_AURA_APPLIED", "Whirlwind", 17207)
	self:Log("SPELL_AURA_APPLIED", "LynxRush", 43153)
	self:Log("SPELL_AURA_APPLIED", "ClawRage", 43150)
	self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED") -- 3.3.5: Flame Pillar is only a cast of the unit (fight log)
	self:Log("SPELL_CAST_SUCCESS", "CreepingParalysis", 43095)
	self:Log("SPELL_CAST_SUCCESS", "FlameBreath", 43215)
	self:Log("SPELL_CAST_SUCCESS", "FlameWhirl", 43213)
	self:Log("SPELL_CAST_SUCCESS", "GrievousThrowSuccess", 43093)
	self:RegisterEvent("CHAT_MSG_MONSTER_YELL")
	self:RegisterEvent("UNIT_HEALTH")
end

function mod:OnEngage()
	self:SetStage(1)
	bleedTargets = {}
	prevClawRage, prevPillar = 0, 0
	self.yelledStage = nil
	-- 3.3.5: the fight logs of the user (10 normal, 8 pulls): Whirlwind 6.9-7.2s, Grievous Throw 17.9-18.1s (DBM 9.5/20)
	self:CDBar(17207, 7)
	self:CDBar(43093, 17.9)
	self:Berserk(600)
end

--------------------------------------------------------------------------------
-- Event Handlers
--

function mod:CHAT_MSG_MONSTER_YELL(_, msg)
	if msg:find(L.engage_trigger, nil, true) then
		if not self:IsEngaged() then self:Engage() end -- DBM RegisterCombat("yell")
		return
	elseif not self:IsEngaged() then
		return
	end
	-- 3.3.5: the yells seen on Sirus first, then the DBM ones; the bear and lynx texts of DBM are the stages 2 and 4
	local stage = (msg == L.bear_yell or msg == L.bear_trigger or msg:find(L.stage2_trigger, nil, true)) and 2
		or (msg == L.hawk_yell or msg:find(L.stage3_trigger, nil, true)) and 3
		or (msg == L.lynx_yell or msg == L.lynx_trigger or msg:find(L.stage4_trigger, nil, true)) and 4
		or (msg == L.dragon_yell or msg:find(L.stage5_trigger, nil, true)) and 5
	if not stage or self:GetStage() > stage or (self:GetStage() == stage and self.yelledStage == stage) then return end
	self.yelledStage = stage
	self:SetStage(stage)
	self:Message("stages", "cyan", CL.stage:format(stage), false)
	self:PlaySound("stages", "long")
	-- 3.3.5: the first casts after the yell, the fight logs of the user (10 normal, 23.11 and 30.11.2026)
	if stage == 2 then
		self:StopBar(17207)
		self:StopBar(43093)
		self:CDBar(43095, 11.1) -- 11.1-11.7s, 7 of 7 (DBM 20)
	elseif stage == 3 then
		self:StopBar(43095)
	elseif stage == 4 then
		self:CDBar(43150, 10.3) -- 10.3-10.4s, 3 of 3
		self:CDBar(43153, 19.2) -- 19.2-19.4s, 3 of 3 (DBM 10)
	elseif stage == 5 then
		self:StopBar(43150)
		self:StopBar(43153)
		self:CDBar(43213, 9.6) -- 9.6-9.9s, 3 of 3
		self:CDBar(43215, 20.6) -- 20.6-20.9s, 3 of 3
		self:CDBar(43216, 31.7) -- 31.7-31.9s, 2 of 2
	end
end

function mod:UNIT_HEALTH(_, unit)
	if not self:IsEngaged() or self:MobId(self:UnitGUID(unit)) ~= 23863 then return end
	local hp, stage = self:GetHealth(unit), self:GetStage()
	if stage == 1 and hp <= 81 then
		self:SetStage(2)
		self:Message("stages", "cyan", L.stage_soon:format(L.bear), false)
	elseif stage == 2 and hp <= 61 then
		self:SetStage(3)
		self:Message("stages", "cyan", L.stage_soon:format(L.hawk), false)
	elseif stage == 3 and hp <= 41 then
		self:SetStage(4)
		self:Message("stages", "cyan", L.stage_soon:format(L.lynx), false)
	elseif stage == 4 and hp <= 20 then
		self:SetStage(5)
		self:Message("stages", "cyan", L.stage_soon:format(L.dragon), false)
	end
end

function mod:GrievousThrow(args)
	-- 3.3.5: no message with the target's name in the middle of the screen (user's request), only "on YOU"
	if self:Me(args.destGUID) then
		self:PersonalMessage(43093)
	end
	self:CustomIcon(throwMarker, args.destName, 7)
	self:ScheduleTimer("CustomIcon", 4, throwMarker, args.destName)
end

function mod:GrievousThrowSuccess()
	self:CDBar(43093, 10)
end

function mod:Whirlwind()
	self:CDBar(17207, 17)
end

function mod:AnnounceBleeds()
	-- 3.3.5: no list of the bleeding players in the middle of the screen (user's request), only "on YOU"
	for i = 1, #bleedTargets do
		if bleedTargets[i] == self:UnitName("player") then
			self:PersonalMessage(43153)
			break
		end
	end
	bleedTargets = {}
	self.bleedTimer = nil
	self:CDBar(43153, 20)
end

function mod:LynxRush(args)
	if self:Player(args.destFlags) then
		bleedTargets[#bleedTargets + 1] = args.destName
	end
	if not self.bleedTimer then
		self.bleedTimer = self:ScheduleTimer("AnnounceBleeds", 1.5)
	end
end

-- 3.3.5: Claw Rage, the fight logs of the user: the first 10.3s after the lynx yell, then every 22-27s (seen as the
-- debuff of the first target, it may jump to a second one 2s later). No name in the middle of the screen.
function mod:ClawRage(args)
	if args.time - prevClawRage > 10 then
		prevClawRage = args.time
		self:Message(43150, "orange")
		self:CDBar(43150, 22)
	end
	if self:Me(args.destGUID) then
		self:PersonalMessage(43150)
		self:PlaySound(43150, "alarm")
	end
end

-- 3.3.5: Flame Pillar, the fight logs of the user: only UNIT_SPELLCAST_SUCCEEDED of Zul'jin, every 10 or 20s (DBM 10)
function mod:UNIT_SPELLCAST_SUCCEEDED(_, unit, _, _, spellName)
	if spellName ~= self:SpellName(43216) or GetTime() - prevPillar < 3 then return end
	if self:MobId(self:UnitGUID(unit)) ~= 23863 then return end
	prevPillar = GetTime()
	self:Message(43216, "red")
	self:PlaySound(43216, "alarm")
	self:CDBar(43216, 10)
end

function mod:CreepingParalysis(args)
	self:Message(43095, "orange")
	self:CDBar(43095, 20)
end

function mod:FlameBreath()
	self:CDBar(43215, 10)
end

function mod:FlameWhirl()
	self:CDBar(43213, 12)
end
