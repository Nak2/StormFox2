--[[-------------------------------------------------------------------------
Creates or finds map entities
	Hook:
		StormFox2.PostEntityScan 			Gets called after StormFox have located the map entities.
	Convar:
		sf_enable_mapsupport
---------------------------------------------------------------------------]]
StormFox2.Ent = {}
CreateConVar("sf_enable_mapsupport","1",{FCVAR_REPLICATED,FCVAR_ARCHIVE},"StormFox2.setting.mapsupport")
-- Entities StormFox keeps a reference to are kept on map cleanup (gmod_admin_cleanup).
	local function KeepOnCleanup( tEnts )
		for _, ent in ipairs( tEnts ) do
			if IsValid( ent ) then
				ent:AddEFlags( EFL_KEEP_ON_RECREATE_ENTITIES )
			end
		end
		return tEnts
	end
-- Find or creat entities
	local function GetOrCreate(str,only_get)
		local l = ents.FindByClass(str)
		local con = GetConVar("sf_enable_mapsupport")
		if #l > 0 then
			local s = string.rep(" ",24 - #str)
			MsgC( "	", Color(255,255,255), str, s, Color(55,255,55), "Found", Color( 255, 255, 255), "\n" )
			return KeepOnCleanup( l )
		end
		if not con:GetBool() or only_get then -- Disabled mapsupport or don't create
			local s = string.rep(" ",24 - #str)
			MsgC( "	", Color(255,255,255), str, s, Color(255,55,55), "Not found", Color( 255, 255, 255), "\n" )
			return
		end
		local ent = ents.Create(str)
		ent:Spawn();
		ent:Activate();
		ent._sfcreated = true
		local s = string.rep(" ",24 - #str)
		MsgC( "	", Color(255,255,255), str, s, Color(155,155,255), "Created", Color( 255, 255, 255), "\n" )
		return KeepOnCleanup( {ent} )
	end
	-- StormFox draws its own sun, so the map's sun is turned off unless the sky-effects are disabled.
	local function SetMapSun( bEnabled )
		for _, ent in ipairs( ents.FindByClass( "env_sun" ) ) do
			ent:Fire( bEnabled and "TurnOn" or "TurnOff" )
		end
	end
	StormFox2.Setting.Callback("enable_skyeffects", function(bSkyEffects)
		SetMapSun( not bSkyEffects )
	end, "StormFox2.Entities.MapSun")
	-- We need to use this function, as some entities spawn regardless of what the map has.
	local function findEntities()
		StormFox2.Msg( "Scanning mapentities ..." )
		if StormFox2.Setting.Get("enable_skyeffects", true) then
			SetMapSun( false )
		end
		StormFox2.Ent.env_skypaints = GetOrCreate( "env_skypaint" )
		StormFox2.Ent.light_environments = GetOrCreate( "light_environment", true)
		StormFox2.Ent.env_fog_controllers = GetOrCreate( "env_fog_controller" )
		StormFox2.Ent.shadow_controls = GetOrCreate( "shadow_control", true )
		StormFox2.Ent.env_tonemap_controllers = GetOrCreate("env_tonemap_controller", true )
		StormFox2.Ent.env_winds = GetOrCreate("env_wind", true ) -- Can't spawn the wind controller without problems
		StormFox2.Ent.env_tonemap_controller = GetOrCreate( "env_tonemap_controller", true)
		-- Kill TF2 sun
		for k,v in ipairs(ents.FindByModel("models/props_skybox/sunnoon.mdl")) do
			if v:IsValid() then
				v:SetNoDraw( true )
			end
		end
		--[[-------------------------------------------------------------------------
		Gets called when StormFox has handled map-entities.
		---------------------------------------------------------------------------]]
		hook.Run( "StormFox2.PostEntityScan" )
	end
-- If this is first run, wait for InitPostEntity.
	hook.Add("StormFox2.InitPostEntity","StormFox2.Entities",findEntities)
	hook.Add("PostCleanupMap","StormFox2.Entities",findEntities)
-- Tell clients about explosions
	util.AddNetworkString("StormFox2.entity.explosion")
	hook.Add("EntityRemoved","StormFox2.Entitys.Explosion",function(ent)
		if ent:GetClass() ~= "env_explosion" then return end
		local t = ent:GetKeyValues()
		net.Start("StormFox2.entity.explosion")
			net.WriteVector(ent:GetPos())
			net.WriteUInt(t.iRadiusOverride or t.iMagnitude, 16)
			net.WriteUInt(t.iMagnitude, 16)
		net.SendPVS(ent:GetPos())
		hook.Run("StormFox2.Entitys.OnExplosion", ent:GetPos(), t.iRadiusOverride, t.iMagnitude)
	end)