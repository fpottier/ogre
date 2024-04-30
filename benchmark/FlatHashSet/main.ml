open Printf

module B = Common.Benchmark
module O = Ogre.FlatHashSet.Make(Int)
module H = Hashtbl.Make(Int)

let n = 1000000

let u = 100000000

let xs =
  Array.init n (fun _i -> Random.int u)

let flat_insertions =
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

let htbl_insertions =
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

let () =
  assert (Ogre.Profile.release)

let () =
  B.drive_and_display flat_insertions;
  B.drive_and_display htbl_insertions;
  ()
