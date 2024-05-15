open Printf

module B = Common.Benchmark

let n = 100_000_000

let u = n

let array_shuffle ~rand a = (* Fisher-Yates *)
  let open Array in
  for i = length a - 1 downto 1 do
    let j = rand (i + 1) in
    let v = get a i in
    set a i (get a j);
    set a j v
  done

let bigarray_shuffle ~rand a = (* Fisher-Yates *)
  let open Bigarray.Array1 in
  for i = dim a - 1 downto 1 do
    let j = rand (i + 1) in
    let v = get a i in
    set a i (get a j);
    set a j v
  done

let make_rand n =
  let rand = Array.init n (fun i -> Random.int (i + 1)) in
  let rand i = rand.(i - 1) in
  rand

let quota n =
  if n <= 1_000_000 then "1.0s"
  else if n <= 10_000_000 then "10.0s"
  else "40.0s"

let array_allocation =
  let name = sprintf "Allocating an array of size %d (Array)" n
  and quota = quota n
  and basis = n
  and run () =
    let rand = make_rand n in
    fun () ->
      let _a = Array.init n (fun i -> rand (i + 1)) in
      ()
  in
  B.benchmark ~name ~quota ~basis ~run

let array_allocation_and_shuffling =
  let name = sprintf "Allocating and shuffling an array of size %d (Array)" n
  and quota = quota n
  and basis = n
  and run () =
    let rand = make_rand n in
    fun () ->
      let a = Array.init n (fun i -> rand (i + 1)) in
      array_shuffle ~rand a
  in
  B.benchmark ~name ~quota ~basis ~run

let bigarray_allocation =
  let name = sprintf "Allocating an array of size %d (Bigarray)" n
  and quota = quota n
  and basis = n
  and run () =
    let rand = make_rand n in
    fun () ->
      let module A = Bigarray.Array1 in
      let a = A.create Int C_layout n in
      for i = 0 to n - 1 do A.set a i (rand (i + 1)) done; (* initialization *)
      ()
  in
  B.benchmark ~name ~quota ~basis ~run

let bigarray_allocation_and_shuffling =
  let name = sprintf "Allocating and shuffling an array of size %d (Bigarray)" n
  and quota = quota n
  and basis = n
  and run () =
    let rand = make_rand n in
    fun () ->
      let module A = Bigarray.Array1 in
      let a = A.create Int C_layout n in
      for i = 0 to n - 1 do A.set a i (rand (i + 1)) done; (* initialization *)
      bigarray_shuffle ~rand a
  in
  B.benchmark ~name ~quota ~basis ~run

let () =
  [
    array_allocation;
    array_allocation_and_shuffling;
    bigarray_allocation;
    bigarray_allocation_and_shuffling;
  ]
  |> List.iter B.drive_and_display
