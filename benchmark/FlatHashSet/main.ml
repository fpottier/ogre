open Printf

module Int = struct
  type t = int
  let equal = Int.equal
  let hash = Hashtbl.hash (* in OCaml 5.1, [Int.hash] could be preferred *)
end
module B = Common.Benchmark
module O = Ogre.FlatHashSet.Make(Int)
module H = Hashtbl.Make(Int)

let n = 1000000

let u = 100000000

let xs =
  Array.init n (fun _i -> Random.int u)

let flat_random_insertions =
  let name =
    sprintf "Inserting %d values drawn from a universe of size %d (FlatHashSet)"
      n u
  and quota =
    if n <= 1000000 then "1.0s" else "10.0s"
  and basis =
    n
  and run () () =
    let s = O.create () in
    for i = 0 to n-1 do
      let x = xs.(i) in
      ignore (O.add s x)
    done
  in
  B.benchmark ~name ~quota ~basis ~run

let htbl_random_insertions =
  let name =
    sprintf "Inserting %d values drawn from a universe of size %d (Hashtbl)"
      n u
  and quota =
    if n <= 1000000 then "5.0s" else "10.0s"
  and basis =
    n
  and run () () =
    let s = H.create 128 in
    for i = 0 to n-1 do
      let x = xs.(i) in
      H.add s x ()
    done
  in
  B.benchmark ~name ~quota ~basis ~run

let flat_sequential_insertions =
  let name =
    sprintf "Inserting %d consecutive values (FlatHashSet)"
      n
  and quota =
    if n <= 1000000 then "1.0s" else "10.0s"
  and basis =
    n
  and run () () =
    let s = O.create () in
    for i = 0 to n-1 do
      let x = i in
      ignore (O.add s x)
    done
  in
  B.benchmark ~name ~quota ~basis ~run

let htbl_sequential_insertions =
  let name =
    sprintf "Inserting %d consecutive values (Hashtbl)"
      n
  and quota =
    if n <= 1000000 then "5.0s" else "10.0s"
  and basis =
    n
  and run () () =
    let s = H.create 128 in
    for i = 0 to n-1 do
      let x = i in
      H.add s x ()
    done
  in
  B.benchmark ~name ~quota ~basis ~run

let () =
  assert (Ogre.Profile.release)

let () =
  [
    flat_random_insertions;
    htbl_random_insertions;
    flat_sequential_insertions;
    htbl_sequential_insertions;
  ]
  |> List.iter B.drive_and_display
