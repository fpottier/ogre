module A = Array

module Factory =
  ArrayFactory.Default(struct
    type element = int
    let default = 0
  end)

type vector = {
  (* The logical length of the vector. *)
  mutable length   : int;
  (* The physical capacity of the vector.
     This is the same as the length of the [data] array. *)
  mutable capacity : int;
  (* The data array. *)
  mutable data     : int array;
}

type element = int
type length = int
type capacity = int
type index = int

let[@inline] length v =
  v.length

let[@inline] is_empty v =
  length v = 0

let[@inline] capacity v =
  assert (v.length <= v.capacity);
  assert (v.capacity = A.length v.data);
  v.capacity

(* [new_data_array capacity] allocates a new data array
   whose capacity is [capacity].
   We do not assume that the array is initialized. *)

let[@inline] new_data_array capacity =
  Factory.create capacity

(* [blit data1 ofs1 len1 data2 ofs2] copies a segment of the array [data1],
   described by offset [ofs1] and length [len1], into a segment of the array
   [data2], described by offset [ofs2] and length [len1]. *)

let[@inline] blit data1 ofs1 len1 data2 ofs2 =
  let len = len1 in
  A.blit data1 ofs1 data2 ofs2 len

(* [sub data ofs len] creates a new data array and copies the segment
   described by [data], [ofs] and [len] into it. *)

let[@inline] sub data ofs len =
  A.sub data ofs len

let make capacity =
  let length = 0 in
  let data = new_data_array capacity in
  { length; capacity; data }

let[@inline] create () =
  make 0

let init n f =
  let length = n
  and capacity = n
  and data = new_data_array n in
  (* We do not use [Array.init], because we wish to consistently use
     the factory function [Factory.create]. *)
  for i = 0 to n - 1 do
    data.(i) <- f i
  done;
  { length; capacity; data }

let copy v =
  (* The length of the original vector is the capacity of the new vector. *)
  let { length; data; _ } = v in
  let capacity = length in
  let data = sub data 0 length in
  { length; capacity; data }

let elements v =
  let { length; data; _ } = v in
  sub data 0 length

let[@inline] validate v i =
   assert (0 <= i && i < v.length)

let[@inline] get v i =
  validate v i;
  A.get v.data i

let[@inline] set v i x =
  validate v i;
  A.set v.data i x

let pop v =
  let { length; _ } = v in
  assert (length > 0);
  let i = length - 1 in
  v.length <- i;
  A.get v.data i

let pop_opt v =
  let { length; _ } = v in
  if length > 0 then
    let i = length - 1 in
    v.length <- i;
    Some (A.get v.data i)
  else
    None

let drop v =
  let { length; _ } = v in
  assert (length > 0);
  let i = length - 1 in
  v.length <- i

let truncate v n =
  assert (0 <= n);
  if n < length v then
    v.length <- n

let[@inline] clear v =
  v.length <- 0

let reset v =
  v.length <- 0;
  let capacity = 0 in
  v.capacity <- capacity;
  v.data <- new_data_array capacity

let set_lower_capacity v new_capacity =
  assert (new_capacity < v.capacity);
  v.length <- min v.length new_capacity;
  v.capacity <- new_capacity;
  v.data <- sub v.data 0 new_capacity

let set_higher_capacity v new_capacity =
  assert (new_capacity > v.capacity);
  let new_data = new_data_array new_capacity in
  blit v.data 0 v.length new_data 0;
  v.capacity <- new_capacity;
  v.data <- new_data

let set_capacity v new_capacity =
  assert (0 <= new_capacity);
  if new_capacity < capacity v then
    set_lower_capacity v new_capacity
  else if new_capacity > capacity v then
    set_higher_capacity v new_capacity

(* We jump to size at least 8 in all situations; we grow by a factor of 2
   under a certain threshold, and by a factor of 3/2 beyond this threshold. *)

let[@inline] next_capacity capacity =
  max 8 (
    if capacity <= 512 then capacity * 2
    else capacity + capacity / 2
  )

let ensure_higher_capacity v request =
  let { capacity; _ } = v in
  assert (request > capacity);
  let new_capacity = max (next_capacity capacity) request in
  assert (new_capacity > capacity);
  set_higher_capacity v new_capacity

let[@inline] ensure_capacity v request =
  assert (0 <= request);
  if request > capacity v then
    ensure_higher_capacity v request

let[@inline] ensure_extra_capacity v delta =
  assert (0 <= delta);
  ensure_capacity v (length v + delta)

let fit_capacity v =
  let { length; capacity; data } = v in
  if length < capacity then begin
    v.capacity <- length;
    v.data <- sub data 0 length
  end

let push v x =
  let { length; capacity; data } = v in
  if length < capacity then begin
    A.set data length x;
    v.length <- length + 1
  end
  else begin
    assert (length = capacity);
    ensure_higher_capacity v (length + 1);
    (* Try again. *)
    let { length; capacity; data } = v in
    assert (length < capacity);
    A.set data length x;
    v.length <- length + 1
  end

let[@inline] iter f v =
  let { length; data; _ } = v in
  for i = 0 to length - 1 do
    f (A.get data i)
  done

let find f v =
  let { length; data; _ } = v in
  let rec find i =
    if i = length then
      raise Not_found
    else if f (A.get data i) then
      i
    else
      find (i + 1)
  in
  find 0

let show show v =
  "[|" ^
  Show.separated iter show "; " v ^
  "|]"
