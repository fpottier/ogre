open Printf

module B = Common.Benchmark
let run benchmarks =
  List.iter B.drive_and_display benchmarks

let quota =
  "5.0s"

let () =
  Random.init 42

(* -------------------------------------------------------------------------- *)

(* The implementations that we wish to benchmark. *)

module Int = struct
  type t = int
  let equal = Int.equal
  let hash = Hashtbl.hash (* in OCaml 5.1, [Int.hash] could be preferred *)
end

(* We use -1 and -2 as sentinels. Our generators must be careful not
   to produce these values. *)
module S = struct type t = int let void = (-1) let tomb = (-2) end

module O = Ogre.FlatHashSet.Make(Hector.IntArray)(S)(Int)

module H = struct
  open Hashtbl.Make(Int)
  let create () = create 128
  let add s x = add s x ()
end

(* -------------------------------------------------------------------------- *)

(* Each benchmark is defined as a macro (not a higher-order function)
   because we want to benchmark realistic client code, where calls to
   library functions are inlined (when possible). *)

(* -------------------------------------------------------------------------- *)

(* Fix a universe size. *)

let u = 100_000_000

(* -------------------------------------------------------------------------- *)

(* Sequential insertions. *)

#define SEQADD(n, candidate, create, add) \
( \
  let basis = n \
  and name = sprintf "add (consecutive data, n = %d) (%s)" n candidate \
  and run () () = \
    let s = create () in \
    for i = 0 to n-1 do \
      let x = i in \
      ignore (add s x) \
    done \
  in \
  B.benchmark ~name ~quota ~basis ~run \
)

(* -------------------------------------------------------------------------- *)

(* Random insertions. *)

(* We make sure that all benchmarks use the same random data. *)

let randadd_data =
  let data = ref [||] in
  fun n u ->
    if Array.length !data <> n then
      data := Array.init n (fun _i -> Random.int u);
    !data

#define RANDADD(n, u, candidate, create, add) \
( \
  let basis = n \
  and name = sprintf "add (random data, n = %d, u = %d) (%s)" n u candidate \
  and run () () = \
    let s = create () in \
    let data = randadd_data n u in \
    for i = 0 to n-1 do \
      let x = data.(i) in \
      ignore (add s x) \
    done \
  in \
  B.benchmark ~name ~quota ~basis ~run \
)

let adds n =
  [
    SEQADD(n, "Hashtbl", H.create, H.add);
    SEQADD(n, "FlatHashSet", O.create, O.add);
    RANDADD(n, u, "Hashtbl", H.create, H.add);
    RANDADD(n, u, "FlatHashSet", O.create, O.add);
  ]

(* -------------------------------------------------------------------------- *)

(* Read the command line. *)

let add =
  ref 0

let () =
  Arg.parse [
    "--add", Arg.Set_int add, " <n> Benchmark add";
  ] (fun _ -> ()) "Invalid usage"

let add =
  !add

let possibly n (benchmarks : int -> B.benchmark list) =
  if n > 0 then run (benchmarks n)

(* -------------------------------------------------------------------------- *)

(* Main. *)

let () =
  assert (Ogre.Profile.release)

let () =
  possibly add adds;
  ()
