open Printf

module B = Common.Benchmark
module C = Common.Command

(* -------------------------------------------------------------------------- *)

(* A fixed random seed. *)

let () =
  Random.init 42

(* -------------------------------------------------------------------------- *)

(* [k] is the desired number of operations in the scenario. *)

let k : unit -> int =
  C.int "-k" 1000 "set desired number of operations"

(* -------------------------------------------------------------------------- *)

(* [quota] is the time quota alloted to one benchmark. *)

(* let quota : unit -> string = *)
(*   string "-quota" "5.0s" "set time quota" *)

(* We adapt [quota] based on [k]. *)

let quota () =
  let k = k() in
  if k <= 1_000_000 then
    "2.0s"
  else if k <= 3_000_000 then
    "6.0s"
  else if k <= 10_000_000 then
    "20.0s"
  else if k <= 30_000_000 then
    "60.0s"
  else if k <= 100_000_000 then
    "200.0s"
  else
    "600.0s"

(* -------------------------------------------------------------------------- *)

(* [candidate] is the candidate implementation whose performance must
   be measured. *)

let candidate : unit -> string =
  C.mandatory_string "-candidate" "choose candidate implementation"

(* -------------------------------------------------------------------------- *)

(* We compare several implementations of a minimal UnionFind API. *)

module type API = sig
  type point
  val fresh : unit -> point
  val union : point -> point -> point
  val find : point -> point
end

(* -------------------------------------------------------------------------- *)

(* The implementations that we wish to benchmark. *)

(* Instantiate Ogre.FlatUnionFind. *)

module FlatUnionFind : API = struct
  include Ogre.FlatUnionFind.Make()
end

(* Instantiate [UnionFind]. *)

module UnionFind : API = struct
  include UnionFind
  type point = unit elem
  let fresh = make
end

(* -------------------------------------------------------------------------- *)

(* Each benchmark is defined as a macro (not a higher-order function)
   because we want to benchmark realistic client code, where calls to
   library functions are inlined (when possible). *)

(* -------------------------------------------------------------------------- *)

(* Scenario generation. *)

type index =
  int

(* An instruction type. *)

type itype =
  | ITFresh
  | ITUnion
  | ITFind

(* A concrete instruction. *)

type instruction =
  | IFresh
  | IUnion of index * index
  | IFind of index

(* A scenario consists of two sequences of instructions. The first
   sequence is not timed, and can be used to prepare the data
   structure. The second sequence is timed. *)

type sequence =
  instruction array

type scenario =
  sequence * sequence

(* A recipe is a pair of an integer length [n] and a
   function of an index [i] to an instruction type. *)

type recipe =
  int * (int -> itype)

let empty : recipe =
  0, (fun _ -> assert false)

(* A scenario can be created out of a pair of recipes. *)

type recipes =
  recipe * recipe

(* During scenario generation, the state [s] keeps track of the number
   of points that have been created so far. *)

type state =
  int ref

let pick s =
  assert (!s > 0);
  Random.int !s
    (* TODO we may wish to see what happens when we give higher
       probability to higher indices *)

(* [choose_instruction s it] randomly chooses a concrete instruction
   that corresponds to the instruction type [it]. This choice depends
   on the current state [s]. Furthermore, as a result of this choice,
   [s] is updated. *)

let choose_instruction (s : state) (it : itype) : instruction =
  match it with
  | ITFresh ->
      incr s;
      IFresh
  | ITUnion ->
      IUnion (pick s, pick s)
  | ITFind ->
      IFind (pick s)

(* [choose_sequence s r] randomly chooses an instruction sequence
   that obeys the recipe [r]. *)

let choose_sequence s (r : recipe) : sequence =
  let n, (it : int -> itype) = r in
  Array.init n @@ fun i ->
    choose_instruction s (it i)

(* [print_statistics] prints statistics about a sequence of instructions. *)

let print_statistics (seq : sequence) =
  let fresh, union, find = ref 0, ref 0, ref 0 in
  Array.iter (fun instruction ->
    match instruction with
    | IFresh   -> incr fresh
    | IUnion _ -> incr union
    | IFind  _ -> incr find
  ) seq;
  eprintf "This scenario has %d creations, %d unions, %d finds.\n%!"
    !fresh !union !find

(* [choose_scenario (r1, r2)] randomly chooses a scenario that begins with
   an empty set as the initial state and obeys the pair of recipes [(r1, r2)].
   The recipe [r1] is used to generate a first sequence of instructions
   (initialization). The recipe [r2] is used to generate a second sequence of
   instructions (use). *)

let choose_scenario (r1, r2 : recipes) : scenario =
  let s = ref 0 in
  let seq1 = choose_sequence s r1 in
  let seq2 = choose_sequence s r2 in
  print_statistics seq2;
  seq1, seq2

(* -------------------------------------------------------------------------- *)

(* Scenario execution. *)

module V =
  Hector.Poly

(* [EXECUTE(seq, M)] runs the instruction sequence [seq]
   using the operations provided by the module [M].
   The vector [points] stores the points created so far. *)

#def EXECUTE(seq, M)
  for i = 0 to Array.length seq - 1 do
    match Array.unsafe_get seq i with
    | IFresh ->
        let p = M.fresh() in
        V.push points p
    | IUnion (i1, i2) ->
        let p1 = V.get points i1
        and p2 = V.get points i2 in
        ignore (M.union p1 p2)
    | IFind i ->
        let p = V.get points i in
        ignore (M.find p)
  done
#enddef

(* [BENCHMARK(M)] expands to a benchmark whose name is [name], obeying
   [scenario], using the operations provided by the module [M]. *)

#def BENCHMARK(M)
(
  let seq1, seq2 = scenario in
  let basis = Array.length seq2
  and quota = quota()
  and run () =
    let points : M.point V.vector = V.create() in
    EXECUTE(seq1, M);
    fun () ->
      EXECUTE(seq2, M)
  in
  B.benchmark ~name ~quota ~basis ~run
)
#enddef

(* [CBENCHMARK(c)] expands to a benchmark whose name is [name], obeying
   [scenario], using the operations provided by candidate [c]. *)

#def CBENCHMARK(c)
(
  match c with
  | "FlatUnionFind" ->
      BENCHMARK(FlatUnionFind)
  | "UnionFind" ->
      BENCHMARK(UnionFind)
  | c ->
      eprintf "Error: unknown candidate (%s).\n%!" c;
      exit 1
)
#enddef

(* -------------------------------------------------------------------------- *)

(* [PROMOTE(NAME, F)] requires [F] to be a function of type [unit -> recipes].
   [NAME] is the name of this benchmark. The macro produces a new definition
   of [F] at type [unit -> benchmark]. *)

#def PROMOTE(NAME, F)
  let F () : B.benchmark =
    eprintf "Scenario: %s\n%!" NAME;
    let recipes = F () in
    let scenario = choose_scenario recipes in
    let c = candidate() in
    let name = sprintf "%s (%s)" NAME c in
    CBENCHMARK(c)
#enddef

(* -------------------------------------------------------------------------- *)

(* Specific recipes. *)

(* Creation of fresh points. *)

let creations () : recipes =
  let k = k() in
  let recipe1 = empty
  and recipe2 = k, (fun _ -> ITFresh) in
  recipe1, recipe2

PROMOTE("creations", creations)

(* Just unions. We perform 5k unions on k points. *)

let unions () : recipes =
  let k = k() in
  let recipe1 = k, (fun _ -> ITFresh)
  and recipe2 = 5*k, (fun _ -> ITUnion) in
  recipe1, recipe2

PROMOTE("unions", unions)

(* Just finds. We perform k unions on k points as a preparation.
   Then, we perform k finds. *)

let finds () : recipes =
  let k = k () in
  let recipe1 = 2 * k, (fun i -> if i < k then ITFresh else ITUnion)
  and recipe2 = k, (fun _ -> ITFind) in
  recipe1, recipe2

PROMOTE("finds", finds)

(* -------------------------------------------------------------------------- *)

(* [scheme] is the name of the benchmark that we must run. *)

let scheme : unit -> string =
  C.mandatory_string "-scheme" "choose benchmark scheme"

let benchmark () : B.benchmark =
  match scheme() with
  | "creations" ->
      creations()
  | "unions" ->
      unions()
  | "finds" ->
      finds()
  | s ->
      eprintf "Error: unknown scheme (%s).\n%!" s;
      exit 1

(* -------------------------------------------------------------------------- *)

(* [machine] selects machine-readable or human-readable output. *)

let machine : unit -> bool =
  C.optional_flag "-machine" "request machine-readable output"

(* -------------------------------------------------------------------------- *)

(* Parse. *)

let () =
  C.parse()

(* Act. *)

let () =
  let drive = if machine() then B.drive_and_print else B.drive_and_display in
  let benchmark = benchmark() in
  drive benchmark
