class MedicAlertGameRules extends GameRules;

var MedicAlert ParentMutator;

function ScoreKill(Controller Killer, Controller Killed) {
	if (ZombieBoss(Monster(Killed.Pawn)) != None) {
		ParentMutator.SetTimer(0.0, False);
		ParentMutator.ClearProgressMessages();
	}
	Super.ScoreKill(Killer, Killed);
}

function bool CheckEndGame(PlayerReplicationInfo Winner, string Reason) {
	ParentMutator.SetTimer(0.0, False);
	ParentMutator.ClearProgressMessages();
	if (NextGameRules != None)
		return NextGameRules.CheckEndGame(Winner, Reason);
	return True;
}
