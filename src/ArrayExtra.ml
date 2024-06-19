open Array

let filter_map f a =
  a
  |> Array.to_list
  |> List.filter_map f
  |> Array.of_list

let filter_mapi f a =
  let ys = ref [] in
  Array.iteri (fun i x ->
    match f i x with
    | Some y ->
        ys := y :: !ys
    | None ->
        ()
  ) a;
  Array.of_list (List.rev !ys)

let[@inline] transform f a =
  for i = 0 to length a - 1 do
    a.(i) <- f a.(i)
  done

let compress equal a =
  let n = length a in
  if n <= 1 then
    (* If the length of the array is 0 or 1, there is nothing to do. *)
    n
  else
    (* Now, prepare to copy the elements of the array downwards, in place,
       so as to eliminate duplicate elements. [last] is the last element
       that was read and kept. [!dst] is the number of elements that have
       been kept so far, so it is also the index of the slot that will be
       written next. *)
    let last = ref a.(0) in
    let dst = ref 1 in
    (* Let [src] scan the array. *)
    for src = 1 to n - 1 do
      assert (1 <= !dst && !dst <= src && src < n);
      assert (equal !last a.(src-1));
      let current = a.(src) in
      if current = !last then
        (* Skip this element. *)
        ()
      else begin
        (* Keep this element, copying it down to index [!dst]. *)
        if !dst < src then a.(!dst) <- current;
        last := current;
        incr dst
      end;
      assert (equal !last current);
      assert (equal !last a.(src));
    done;
    !dst

exception Duplicate

let has_adjacent_duplicates equal a =
  let n = length a in
  n > 1 &&
  try
    let last = ref a.(0) in
    for src = 1 to n - 1 do
      assert (equal !last a.(src-1));
      let current = a.(src) in
      if current = !last then
        (* We have identified a duplicate element. *)
        raise Duplicate
      else
        last := current;
      assert (equal !last current);
      assert (equal !last a.(src));
    done;
    false
  with Duplicate ->
    true

let has_duplicates compare a =
  (* Sort the array in place. *)
  sort compare a;
  (* Test for adjacent duplicates. *)
  let equal x y = (compare x y = 0) in
  has_adjacent_duplicates equal a

let iter_except_adjacent_duplicates equal f a =
  let n = length a in
  if n = 0 then
    ()
  else begin
    f a.(0);
    if n > 1 then
      let last = ref a.(0) in
      for src = 1 to n - 1 do
        assert (equal !last a.(src-1));
        let current = a.(src) in
        if current = !last then
          (* We have identified a duplicate element. Skip it. *)
          ()
        else begin
          (* Process this element and continue. *)
          f current;
          last := current
        end;
        assert (equal !last current);
        assert (equal !last a.(src));
      done
  end

let sort_and_iter_unique compare f a =
  (* Sort the array in place. *)
  sort compare a;
  (* Iterate over the array, ignoring adjacent duplicates. *)
  let equal x y = (compare x y = 0) in
  iter_except_adjacent_duplicates equal f a

type run =
  int * int

let rec foreach_increasing_run_in_slice compare yield accu a i n =
  assert (0 <= i && i <= n && n <= length a);
  if i = n then
    (* There are no more runs. *)
    accu
  else
    (* A new run begins at index [i]. *)
    let last = a.(i)
    and j = i + 1 in
    scan compare yield accu a i last j n

and scan compare yield accu a i last j n =
  assert (0 <= i && i <= j && j <= n && n <= length a);
  if j = n then
    (* The run [i, j] ends here,
       and the loop ends as well. *)
    yield accu (i, j)
  else
    let current = a.(j) in
    if compare last current < 0 then
      (* The current run continues. *)
      let last = current
      and j = j + 1 in
      scan compare yield accu a i last j n
    else
      (* The run [i, j] ends here,
         and the loop continues. *)
      let accu = yield accu (i, j) in
      let last = current
      and i = j
      and j = j + 1 in
      scan compare yield accu a i last j n

let foreach_increasing_run compare yield accu a =
  let i = 0
  and n = length a in
  foreach_increasing_run_in_slice compare yield accu a i n

let increasing_runs compare a =
  let yield runs run = (run :: runs) in
  foreach_increasing_run compare yield [] a
  |> List.rev
