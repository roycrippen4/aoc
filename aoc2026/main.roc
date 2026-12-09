println! = |value| {
	echo!(Str.inspect(value).concat("\n"))
}

todo! = |message| {
	crash "TODO: ${message}"
}

unimplemented! = || crash "UNIMPLEMENTED"

unreachable! = || crash "Unreachable"

Part := [One, Two, Both].{
	to_str : Part -> Str
	to_str = |part| {
		match part {
			One => "One"
			Two => "Two"
			Both => "Both"
		}
	}

	from_str : Str -> Try(Part, [InvalidPart])
	from_str = |s| {
		if ["one", "One", "1"].contains(s) {
			return Ok(One)
		}

		if ["two", "Two", "2"].contains(s) {
			return Ok(Two)
		}

		Err(InvalidPart)
	}

	from_u64 : U64 -> Part
	from_u64 = |int| {
		if (int == 1)
			One
		else if (int == 2)
			Two
		else
			Both
	}
}

Args := [
	Some({ part : Part, day : U64 }),
	None,
].{
	default = None

	ArgsParseError : [
		OnlyPartFlag,
		InvalidFlag(Str),
		MissingParameter(FlagType),
		InvalidParameter(FlagType, Str),
		UnknownArgument,
	]

	FlagType : [Day, Part]

	to_str : Args -> Str
	to_str = |args| {
		match args {
			Some({ part, day }) =>
				\\Args:
				\\  part: ${part.to_str()}
				\\  day:  ${day.to_str()}
			None =>
				"Args: none passed"
		}
	}

	is_day_flag : Str -> Bool
	is_day_flag = |arg| {
		trimmed = arg.trim()
		trimmed.is_eq("--day") or trimmed.is_eq("-d")
	}

	is_part_flag : Str -> Bool
	is_part_flag = |arg| {
		trimmed = arg.trim()
		trimmed.is_eq("--part") or trimmed.is_eq("-p")
	}

	is_flag : Str -> Bool
	is_flag = |arg| is_part_flag(arg) or is_day_flag(arg)

	validate_parameter : FlagType, U64 -> Try(_, ArgsParseError)
	validate_parameter = |flag_type, param_value| match flag_type {
		Part if param_value == 1 or param_value == 2 => Ok({})
		Day if param_value >= 1 and param_value <= 25 => Ok({})

		Part => Err(
			InvalidParameter(flag_type, "--part or -p only accepts the values 1 or 2"),
		)
		Day => Err(
			InvalidParameter(flag_type, "--day or -d flag only accepts the values between 1 and 25"),
		)
	}

	parse_arg! : [First, Second], List(Str) => Try((FlagType, U64), ArgsParseError)
	parse_arg! = |group, args_list| {
		expect !args_list.is_empty()

		offset = match group {
			First => 0
			Second => 2
		}

		match (args_list.get(0 + offset), args_list.get(1 + offset)) {
			# The flag list should contain at least one string
			# Is checked at the top of the function
			(Err(_), _) => unreachable!()

			# don't care about the parameter if the flag is invalid
			(Ok(flag), _) if (!is_flag(flag)) => Err(InvalidFlag(flag))

			# valid flag, missing parameter
			(Ok(flag), Err(_)) => {
				flag_type = if (is_day_flag(flag)) Day else Part
				Err(MissingParameter(flag_type))
			}

			# happy path
			(Ok(flag), Ok(param_str)) => {
				flag_type : FlagType
				flag_type = if (is_day_flag(flag)) Day else Part

				param = U64.from_str(param_str) ? |_| {
					InvalidParameter(
						flag_type,
						\\parameter `${param_str}` could not be parsed into a U64
						\\the `${flag}` flag only accepts integer values
					)
				}

				Ok((flag_type, param))
			}

		}
	}

	parse! : List(Str) => Try(Args, ArgsParseError)
	parse! = |args_list| {
		if (args_list.is_empty()) return Ok(default)

		day_flag_found = args_list.contains("--day") or args_list.contains("-d")
		part_flag_found = args_list.contains("--part") or args_list.contains("-p")

		if (part_flag_found and !day_flag_found) return Err(OnlyPartFlag)

		if (args_list.len() > 4) return Err(UnknownArgument)

		(flag1, param1) = parse_arg!(First, args_list)?
		validate_parameter(flag1, param1)?

		if args_list.len() > 2 {
			(flag2, param2) = parse_arg!(Second, args_list)?
			validate_parameter(flag2, param2)?

			part = if (flag2 == Part) Part.from_u64(param2) else Part.from_u64(param1)
			day = if (flag1 == Day) param1 else param2

			Ok(Some({ day, part }))
		} else {
			Ok(Some({ day: param1, part: Both }))
		}
	}

}

expect {
	## EXPECT PART AND DAY

	result = Args.Some({ part: Part.One, day: 1 }).to_str()

	expected =
		\\Args:
		\\  part: One
		\\  day:  1

	expected == result
}

expect {
	## EXPECT NO ARGUMENTS

	result = Args.None.to_str()
	expected = "Args: none passed"
	expected == result
}

main! = |raw_args| {
	args = Args.parse!(raw_args)?
	dbg args.to_str()

	Ok({})
}
