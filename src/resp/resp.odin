package resp

import "core:bytes"
import "core:strconv"
import "core:strings"

ValueType :: enum {
	simple_string,
	simple_error,
	integer,
	bulk_string,
	null_bulk_string,
	array,
}

Value :: struct {
	typ:   ValueType,
	str:   string,
	num:   i64,
	flag:  bool,
	items: [dynamic]Value,
}

parse :: proc(data: []u8) -> (Value, int) {
	if len(data) == 0 {
		return Value{}, 0
	}

	switch data[0] {
	case '+':
		crlf := bytes.index(data, []u8{'\r', '\n'})
		if crlf < 0 {return Value{}, 0}
		return Value{typ = .simple_string, str = string(data[1:crlf])}, crlf + 2

	case '-':
		crlf := bytes.index(data, []u8{'\r', '\n'})
		if crlf < 0 {return Value{}, 0}
		return Value{typ = .simple_error, str = string(data[1:crlf])}, crlf + 2

	case ':':
		crlf := bytes.index(data, []u8{'\r', '\n'})
		if crlf < 0 {return Value{}, 0}
		num, _ := strconv.parse_i64(string(data[1:crlf]))
		return Value{typ = .integer, num = num}, crlf + 2

	case '$':
		crlf := bytes.index(data[1:], []u8{'\r', '\n'})
		if crlf < 0 {return Value{}, 0}
		length, ok := strconv.parse_i64(string(data[1:1 + crlf]))
		if !ok {return Value{}, 0}
		if length == -1 {
			return Value{typ = .null_bulk_string}, 1 + crlf + 2
		}
		str_start := 1 + crlf + 2
		return Value {
				typ = .bulk_string,
				str = string(data[str_start:str_start + cast(int)length]),
			},
			str_start + cast(int)length + 2

	case '*':
		crlf := bytes.index(data[1:], []u8{'\r', '\n'})
		if crlf < 0 {return Value{}, 0}
		count, ok := strconv.parse_i64(string(data[1:1 + crlf]))
		if !ok {return Value{}, 0}
		items := make([dynamic]Value)
		offset := 1 + crlf + 2
		for _ in 0 ..< cast(int)count {
			item, consumed := parse(data[offset:])
			append(&items, item)
			offset += consumed
		}
		return Value{typ = .array, items = items}, offset
	}

	return Value{}, 0
}


Bulk :: proc(data: string) -> []u8 {
	buf := make([dynamic]u8)
	bdata := transmute([]u8)data
	length := len(bdata)
	append(&buf, '$')
	len_buf: [32]u8
	append(&buf, strconv.write_int(len_buf[:], i64(length), 10))
	append(&buf, "\r\n")
	append(&buf, ..bdata)
	append(&buf, "\r\n")
	return buf[:]
}

BulkNull :: proc() -> []u8 {
	null := "$-1\r\n"
	return transmute([]u8)null
}

Integer :: proc(num: int) -> []u8 {
	buf := make([dynamic]u8)
	append(&buf, ':')
	len_buf: [32]u8
	append(&buf, strconv.write_int(len_buf[:], i64(num), 10))
	append(&buf, "\r\n")
	return buf[:]
}

Simple :: proc(data: string) -> []u8 {
	buf := make([dynamic]u8)
	append(&buf, "+")
	append(&buf, data)
	append(&buf, "\r\n")
	return buf[:]
}

Ok :: proc() -> []u8 {
	ok := "+OK\r\n"
	return transmute([]u8)ok
}

Error :: proc(msg: string) -> []u8 {
	buf := make([dynamic]u8)
	append(&buf, "-ERR ")
	append(&buf, msg)
	append(&buf, "\r\n")

	return buf[:]
}

Array :: proc(v: [dynamic]string, start: string, end: string) -> []u8 {
	istart: int
	iend: int
	ok: bool
	istart, ok = strconv.parse_int(start)
	if !ok {
		for val, i in v {
			if val == start {
				istart = i
				break
			}
		}
	}
	iend, ok = strconv.parse_int(end)
	if !ok {
		for val, i in v {
			if val == end {
				iend = i
				break
			}
		}
	}

	list_length := len(v)

	if istart < 0 {
		if -istart >= list_length {
			istart = 0
		} else {
			istart = list_length + istart
		}
	}

	if iend < 0 {
		if -iend >= list_length {
			iend = 0
		} else {
			iend = list_length + iend
		}
	}

	if istart >= list_length || istart > iend {
		return ArrayEmpty()
	}

	if iend >= list_length {
		iend = list_length - 1
	}

	slice_array := v[istart:iend + 1]
	length := len(slice_array)

	buf := make([dynamic]u8)
	append(&buf, "*")
	len_buf: [32]u8
	append(&buf, strconv.write_int(len_buf[:], i64(length), 10))
	append(&buf, "\r\n")
	for i := 0; i < length; i += 1 {
		append(&buf, transmute(string)Bulk(slice_array[i]))
	}

	return buf[:]
}


ConcreteArray :: proc(v: [dynamic]string) -> []u8 {
	length := len(v)

	buf := make([dynamic]u8)
	append(&buf, "*")
	len_buf: [32]u8
	append(&buf, strconv.write_int(len_buf[:], i64(length), 10))
	append(&buf, "\r\n")
	for i := 0; i < length; i += 1 {
		append(&buf, transmute(string)Bulk(v[i]))
	}

	return buf[:]
}

EncodeArray :: proc(items: [][]u8) -> []u8 {
	buf := make([dynamic]u8)
	append(&buf, "*")
	len_buf: [32]u8
	append(&buf, strconv.write_int(len_buf[:], i64(len(items)), 10))
	append(&buf, "\r\n")
	for item in items {
		append(&buf, ..item)
	}
	return buf[:]
}

ArrayEmpty :: proc() -> []u8 {
	arr := "*0\r\n"
	return transmute([]u8)arr
}

NullArray :: proc() -> []u8 {
	arr := "*-1\r\n"
	return transmute([]u8)arr
}

clone_value :: proc(v: ^Value) -> Value {
	result: Value
	result.typ = v.typ
	result.num = v.num
	if v.str != "" {
		result.str = strings.clone(v.str)
	}
	if len(v.items) > 0 {
		result.items = make([dynamic]Value)
		for &item in v.items {
			append(&result.items, clone_value(&item))
		}
	}
	return result
}

free_value :: proc(v: ^Value) {
	if v.str != "" {
		delete(v.str)
	}
	for &item in v.items {
		free_value(&item)
	}
	delete(v.items)
}
