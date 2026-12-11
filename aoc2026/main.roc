app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import cli.Stdout
import cli.Stderr
import cli.File
import cli.OsStr

help =
	\\Usage: aoc2026 [OPTION]...
	\\CLI runner for Advent of Code 2026 solutions written in Roc
	\\
	\\Roc github: https://github.com/roc-lang/roc
	\\
	\\With no OPTION run all parts for all problems
	\\
	\\  -d, --day  [1-25]    select the problem to run by the day it was released
	\\  -p, --part [1, 2]    run either part 1 or part 2, requires -d. Both parts run when not present
	\\  -f, --fetch          fetch data files from the Advent of Code website. Ignores all other options
	\\  -h, --help           display this help and exit. Ignores all other options
	\\
	\\Examples:
	\\  aoc2026 -d 5 -p 1    run part 1 for day 5
	\\  aoc2026 --day 1      run both parts for day 1
	\\  aoc2026 --fetch      run the data fetching routine
	\\  aoc2026              run both parts for all days
	\\

# Print an error message to stderr with some simple formatting
errmsg! = |msg| {
	red = "\u(1b)[31m"
	default = "\u(1b)[0m"
	error = "${red}error${default}"
	Stderr.line!("${error}: ${msg}\n")
}

# Exits the program with the help message
exit_with_help! : [Ok, Error(Str)] => Try(_, _)
exit_with_help! = |exit_type| {
	match exit_type {
		Ok => {
			Stdout.line!(help)?
			Err(Exit(0))
		}
		Error(msg) => {
			errmsg!(msg)?
			Stderr.line!("${help}")?
			Err(Exit(1))
		}
	}
}

contains_help : List(Str) -> Bool
contains_help = |args| args.contains("--help") or args.contains("-h")

contains_fetch : List(Str) -> Bool
contains_fetch = |args| args.contains("--fetch") or args.contains("-f")

contains_day : List(Str) -> Bool
contains_day = |args| args.contains("--day") or args.contains("-d")

contains_part : List(Str) -> Bool
contains_part = |args| args.contains("--part") or args.contains("-p")

is_day : Str -> Bool
is_day = |str| str.is_eq("--day") or str.is_eq("-d")

is_part : Str -> Bool
is_part = |str| str.is_eq("--part") or str.is_eq("-p")

day_is_valid : U8 -> Bool
day_is_valid = |day| day >= 1 and day <= 25

part_is_valid : U8 -> Bool
part_is_valid = |part| part == 1 or part == 2

map_index_error : _ -> [Error(Str)]
map_index_error = |_| Error("Failed to index into argument list")

parse_u8 = |str| match U8.from_str(str) {
	Ok(value) => Ok(value)
	Err(_) => Err(Error("Failed to parse ${str} as a U8"))
}

Arg : { type : [Day, Part], value : U8 }

parse_arg : List(Str) -> Try(Arg, _)
parse_arg = |chunk| {
	type_str = chunk.get(0).map_err(map_index_error)?

	type = if (is_day(type_str))
		Day
	else if (is_part(type_str))
		Part
	else
		return Err(Error("Unknown OPTION \"${type_str}\""))

	value_str = chunk.get(1).map_err(map_index_error)?
	value = parse_u8(value_str)?

	match type {
		Part if part_is_valid(value) => {}
		Day if day_is_valid(value) => {}
		_ => return Err(Error("Invalid value ${value_str} for ${type_str}"))
	}

	Ok({ type, value })
}

Args : { day : U8, part : U8 }

parse_args : List(Str) -> Try(Args, _)
parse_args = |args| {
	expect args.len() == 4

	chunks = args.chunks_of(2)

	first : Arg
	first = chunks.get(0).map_err(map_index_error)? |> parse_arg()?

	second : Arg
	second = chunks.get(1).map_err(map_index_error)? |> parse_arg()?

	day = if (first.type == Day) first.value else second.value
	part = if (first.type == Day) second.value else first.value

	Ok({ day: day, part: part })
}

fetch_data! : () => Try({}, _)
fetch_data! = || {
	Stdout.line!("fetching data...")
}

main! : List(OsStr) => Try({}, _)
main! = |raw_args| {
	# Immediately execute everything if no arguments are passed
	if raw_args.is_empty() {
		Stdout.line!("Run all").map_err(|_| Exit(1))?
		return Err(Exit(0))
	}

	encoding_results = raw_args.map(OsStr.to_str_try) # try to convert to utf8

	if encoding_results.any(Try.is_err) {
		return exit_with_help!(Error("Invalid UTF-8 byte sequence in input arguments"))
	}

	args : List(Str)
	args = raw_args.keep_oks(OsStr.to_str_try)

	# early exit for --help and --fetch
	if (contains_help(args)) return exit_with_help!(Ok)
	if (contains_fetch(args)) return fetch_data!()

	has_day_flag = contains_day(args)
	has_part_flag = contains_part(args)

	# -d is expected to be present by now
	if !has_day_flag {
		hint = "\u(1b)[32mhint\u(1b)[0m"

		msg =
			\\Invalid arguments in input 
			\\${hint} : expected -d to be present
			\\

		return exit_with_help!(Error(msg))
	}

	# only -d present
	if !has_part_flag {
		errmsg = Error("-d requires a value between 1 and 25")

		if args.len() != 2 {
			return exit_with_help!(errmsg)
		}

		day = args.get(1).map_err(map_index_error)? |> U8.from_str()?

		if !day_is_valid(day) {
			return exit_with_help!(errmsg)
		}

		Stdout.line!("Run both parts for day ${day.to_str()}")?
		return Err(Exit(1))
	}

	# both -d and -p present
	expect has_day_flag and has_part_flag

	if args.len() < 4 {
		return exit_with_help!(Error("OPTION is missing a parameter"))
	}

	if args.len() > 4 {
		return exit_with_help!(Error("Expected fewer parameters"))
	}

	{ day, part } = match parse_args(args) {
		Ok(v) => v
		Err(e) => return exit_with_help!(e)
	}

	Stdout.line!("Run day ${day.to_str()}, part ${part.to_str()}")?

	Ok({})
}
