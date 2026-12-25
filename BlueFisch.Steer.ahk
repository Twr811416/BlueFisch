; ==================================================================================================;
;
;   Control: the steering module (press or release)
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

BfSteer(st, prm := "") {
	static bias := 0, acc := 0
	if (st = "reset")
		{
		bias := 0, acc := 0
		return 0
		}
	fx := st.fishX + ((prm.look > 0) ? st.fishV * prm.look : 0)
	pos := st.barX - fx, rel := st.barV - st.fishV
	stopD := Abs(rel) * prm.stop
	halfW := st.runW / 2
	rs := (prm.rs > 0) ? prm.rs : 1
	zoneE := Min(36 / rs, st.runW * 0.35), zoneV := 120 / rs
	if (fx < st.trackL + halfW)
		return 0
	if (fx > st.trackR - halfW)
		return 1
	if (Abs(pos) <= zoneE and Abs(rel) <= zoneV)
		{
		ckp := 0.0122 * rs, ckd := 0.00488 * rs
		if (st.dt > 0 and st.dt < 0.1)
			bias := Max(-0.2, Min(0.2, bias - 0.25 * ckp * pos * st.dt))
		duty := Max(0, Min(1, 0.463 + bias - ckp * pos - ckd * rel))
		acc += duty
		if (acc >= 1)
			{
			acc -= 1
			return 1
			}
		return 0
		}
	if (fx >= st.runL and fx <= st.runL + st.runW)
		{
		if (pos < -stopD)
			return 1
		if (pos > stopD)
			return 0
		lk := Max(0.02, Min(1.5, (prm.kp > 0) ? prm.kd / prm.kp : 0.12))
		return (pos + rel * lk > 0) ? 0 : 1
		}
	return (prm.kp * pos + prm.kd * rel > 0) ? 0 : 1
}
