package cmd

ping :: #force_inline proc() -> []u8 {
	pong := "+PONG\r\n"
	return transmute([]u8)pong
}
