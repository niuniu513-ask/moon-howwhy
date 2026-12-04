///|
fn main {
  let args = @env.args()
  let offset = argument_offset()
  if args.length() == offset + 1 {
    println(@lib.process_json(args[offset]))
  } else {
    println("{\"ok\":false,\"error\":\"pass one JSON array argument\"}")
  }
}

///|
#cfg(target="js")
fn argument_offset() -> Int32 {
  2
}

///|
#cfg(not(target="js"))
fn argument_offset() -> Int32 {
  1
}
