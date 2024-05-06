let separated iter show sep v =
  let b = Buffer.create 32 in
  let first = ref true in
  iter (fun x ->
    if not !first then Buffer.add_string b sep;
    Buffer.add_string b (show x);
    first := false
  ) v;
  Buffer.contents b
