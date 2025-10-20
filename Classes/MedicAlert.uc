class MedicAlert extends Mutator;

struct SortedPlayerHealth {
	var string PlayerName;
	var int PlayerHealth;
};

var bool MessageStatus;
var string LastState, NameCode, TitleCode;
var config color NameColour, TitleColour;
var config int HealthLimit, MaximumNameLength;
var config string AlertMessage;
var config float UpdateFrequency;

static function FillPlayInfo(PlayInfo PlayInfo) {
	Super.FillPlayInfo(PlayInfo);
	PlayInfo.AddSetting("Medic Alert", "HealthLimit",	"Health limit",		0, 1, "Text",	"3;2:100");
	PlayInfo.AddSetting("Medic Alert", "AlertMessage",	"Alert message",	0, 2, "Text",	"256");
	PlayInfo.AddSetting("Medic Alert", "UpdateFrequency",	"Update frequency",	0, 3, "Text",	"5;0.1:5");
	PlayInfo.AddSetting("Medic Alert", "MaximumNameLength",	"Max name length",	0, 4, "Text",	"2;8:64");
}

static event string GetDescriptionText(string Property) {
	switch (Property) {
		case "HealthLimit":
			return "When player's health drops below this value, medic gets alerted.";
		case "AlertMessage":
			return "Shown above the list of players who need healing.";
		case "UpdateFrequency":
			return "The update frequency in seconds.";
		case "MaximumNameLength":
			return "Maximum player name length. This is used to chop down long names in the alert message.";
		default:
			return Super.GetDescriptionText(Property);
	}
}

function Timer() {
	local controller C;
	local PlayerReplicationInfo PRI;
	local int i, x, PlayerHealth;
	local string CurrentState, Message;
	local array<SortedPlayerHealth> SortedPlayerHealth;
	local color Colour;
	for (i = 0; i < Level.GRI.PRIArray.Length; i++) {
		if (!Level.GRI.PRIArray[i].bOnlySpectator) {
			PlayerHealth = KFPlayerReplicationInfo(Level.GRI.PRIArray[i]).PlayerHealth;
			CurrentState @= PlayerHealth;
			if (PlayerHealth < HealthLimit && PlayerHealth > 0) {
				for (x = 0; x < SortedPlayerHealth.Length; ++x) {
					if (PlayerHealth < SortedPlayerHealth[x].PlayerHealth)
						break;
				}
				SortedPlayerHealth.Insert(x, 1);
				SortedPlayerHealth[x].PlayerName = KFPlayerReplicationInfo(Level.GRI.PRIArray[i]).PlayerName;
				SortedPlayerHealth[x].PlayerHealth = PlayerHealth;
			}
		}
	}
	if (LastState == CurrentState)
		return;
	LastState = CurrentState;
	if (SortedPlayerHealth.Length < 1) {
		ClearProgressMessages();
		return;
	}
	Colour.A = 255;
	Colour.B = 0;
	for (i = 0; i < SortedPlayerHealth.Length; ++i) {
		PlayerHealth = SortedPlayerHealth[i].PlayerHealth;
		Colour.R = Clamp(300 - (2.55 * PlayerHealth),0,255);
		Colour.G = Clamp((2.55 * PlayerHealth) - 30,0,255);
		Message $= NameCode$Left(SortedPlayerHealth[i].PlayerName,MaximumNameLength)$class'Engine.GameInfo'.static.MakeColorCode(Colour)@PlayerHealth$" ";
	}
	Message = Left(Message, Len(Message) - 1);
	for (C = Level.ControllerList; C != None; C = C.nextController) {
		PRI = C.PlayerReplicationInfo;
		if (C.IsA('PlayerController') && KFPlayerReplicationInfo(PRI).ClientVeteranSkill != None && InStr(Caps(String(KFPlayerReplicationInfo(PRI).ClientVeteranSkill.name)),"VETFIELDMEDIC") >= 0) {
			PlayerController(C).SetProgressTime(30);
			PlayerController(C).SetProgressMessage(0, AlertMessage, TitleColour);
			PlayerController(C).SetProgressMessage(1, Message, NameColour);
		}
	}
	MessageStatus = True;
}

function ClearProgressMessages() {
	local controller C;
	local PlayerReplicationInfo PRI;
	if (!MessageStatus)
		return;
	MessageStatus = False;
	for (C = Level.ControllerList; C != None; C = C.nextController) {
		PRI = C.PlayerReplicationInfo;
		if (C.IsA('PlayerController') && KFPlayerReplicationInfo(PRI).ClientVeteranSkill != None && InStr(Caps(String(KFPlayerReplicationInfo(PRI).ClientVeteranSkill.name)),"VETFIELDMEDIC") >= 0)
			PlayerController(C).ClearProgressMessages();
	}
}

function MatchStarting() {
	SetTimer(UpdateFrequency, True);
}

function PostBeginPlay() {
	local GameRules GR;
	Super.PostBeginPlay();
	GR = spawn(class'MedicAlertGameRules');
	MedicAlertGameRules(GR).ParentMutator = Self;
	if (Level.Game.GameRulesModifiers == None)
		Level.Game.GameRulesModifiers = GR;
	else Level.Game.GameRulesModifiers.AddGameRules(GR);
	NameCode = class'Engine.GameInfo'.static.MakeColorCode(NameColour);
	TitleCode = class'Engine.GameInfo'.static.MakeColorCode(TitleColour);
}

defaultproperties {
	MaximumNameLength=16
	UpdateFrequency=0.5
	HealthLimit=100
	AlertMessage="Healing needed!"
	NameColour=(B=255,G=255,R=255,A=255)
	TitleColour=(B=0,G=0,R=255,A=255)
	GroupName="KF-MedicAlert"
	FriendlyName="Medic Alert"
	Description="Alerts the medic(s) when there's players who need healing."
}
