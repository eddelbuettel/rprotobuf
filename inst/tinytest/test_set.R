# Copyright (C) 2026  Randy Lai
#
# This file is part of RProtoBuf.
#
# RProtoBuf is free software: you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 2 of the License, or
# (at your option) any later version.
#
# RProtoBuf is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with RProtoBuf.  If not, see <http://www.gnu.org/licenses/>.

library(RProtoBuf)

if (!exists("protobuf_unittest.TestAllTypes", "RProtoBuf:DescriptorPool")) {
    unittest.proto.file <- system.file("tinytest", "data", "unittest.proto",
                                       package = "RProtoBuf")
    readProtoFiles(file = unittest.proto.file)
}

## set() on repeated enum fields (numeric and string values)
msg <- new(protobuf_unittest.TestAllTypes)
msg$repeated_foreign_enum <- c("FOREIGN_FOO", "FOREIGN_FOO", "FOREIGN_FOO")

set(msg, "repeated_foreign_enum", 2L, 5L)
expect_equal(msg$repeated_foreign_enum, c(4L, 5L, 4L))

set(msg, "repeated_foreign_enum", 2L, "FOREIGN_BAZ")
expect_equal(msg$repeated_foreign_enum, c(4L, 6L, 4L))

set(msg, "repeated_foreign_enum", c(3L, 1L), c(5L, 6L))
expect_equal(msg$repeated_foreign_enum, c(6L, 6L, 5L))

set(msg, "repeated_foreign_enum", c(3L, 1L), c("FOREIGN_FOO", "FOREIGN_BAR"))
expect_equal(msg$repeated_foreign_enum, c(5L, 6L, 4L))

expect_equal(fetch(msg, "repeated_foreign_enum", c(3L, 1L)), c(4L, 5L))

## Invalid enum values must error without mutating
expect_error(set(msg, "repeated_foreign_enum", c(1L, 2L), c(4L, 999L)))
expect_equal(msg$repeated_foreign_enum, c(5L, 6L, 4L))
expect_error(set(msg, "repeated_foreign_enum", c(1L, 2L), c("FOREIGN_FOO", "NO_SUCH_ENUM")))
expect_equal(msg$repeated_foreign_enum, c(5L, 6L, 4L))

## set() on repeated message fields (single index > 1 and non-contiguous indices)
msg <- new(protobuf_unittest.TestAllTypes)
msg$repeated_nested_message <- list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 1L),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 2L),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 3L)
)

set(msg, "repeated_nested_message", 2L,
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 20L))
expect_equal(vapply(msg$repeated_nested_message, function(x) x$bb, integer(1)),
             c(1L, 20L, 3L))

set(msg, "repeated_nested_message", c(3L, 1L), list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 30L),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 10L)
))
expect_equal(vapply(msg$repeated_nested_message, function(x) x$bb, integer(1)),
             c(10L, 20L, 30L))

fetched_msgs <- fetch(msg, "repeated_nested_message", c(3L, 1L))
expect_equal(vapply(fetched_msgs, function(x) x$bb, integer(1)), c(30L, 10L))

## Wrong message type must error without mutating
expect_error(set(msg, "repeated_nested_message", c(1L, 2L), list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 99L),
    new(protobuf_unittest.ForeignMessage, c = 1L)
)))
expect_equal(vapply(msg$repeated_nested_message, function(x) x$bb, integer(1)),
             c(10L, 20L, 30L))

## set() on repeated group fields (TYPE_GROUP)
msg <- new(protobuf_unittest.TestAllTypes)
msg$repeatedgroup <- list(
    new(protobuf_unittest.TestAllTypes.RepeatedGroup, a = 1L),
    new(protobuf_unittest.TestAllTypes.RepeatedGroup, a = 2L),
    new(protobuf_unittest.TestAllTypes.RepeatedGroup, a = 3L)
)

set(msg, "repeatedgroup", 2L,
    new(protobuf_unittest.TestAllTypes.RepeatedGroup, a = 22L))
expect_equal(vapply(msg$repeatedgroup, function(x) x$a, integer(1)),
             c(1L, 22L, 3L))

set(msg, "repeatedgroup", c(3L, 1L), list(
    new(protobuf_unittest.TestAllTypes.RepeatedGroup, a = 33L),
    new(protobuf_unittest.TestAllTypes.RepeatedGroup, a = 11L)
))
expect_equal(vapply(msg$repeatedgroup, function(x) x$a, integer(1)),
             c(11L, 22L, 33L))

## set() and fetch() on repeated bool, string, bytes, and scalar fields
msg <- new(protobuf_unittest.TestAllTypes)
msg$repeated_bool <- c(TRUE, FALSE, TRUE)
set(msg, "repeated_bool", c(3L, 2L), c(FALSE, TRUE))
expect_equal(msg$repeated_bool, c(TRUE, TRUE, FALSE))
expect_equal(fetch(msg, "repeated_bool", c(3L, 1L)), c(FALSE, TRUE))

msg$repeated_uint32 <- c(10, 20, 30)
set(msg, "repeated_uint32", c(3L, 1L), c(300, 100))
expect_equal(msg$repeated_uint32, c(100, 20, 300))

msg$repeated_string <- c("a", "b", "c")
set(msg, "repeated_string", c(3L, 2L), c("C", "B"))
expect_equal(msg$repeated_string, c("a", "B", "C"))
expect_error(set(msg, "repeated_string", 2L, 123L))
expect_equal(msg$repeated_string, c("a", "B", "C"))

msg$repeated_bytes <- list(charToRaw("aa"), charToRaw("bb"), charToRaw("cc"))
set(msg, "repeated_bytes", c(3L, 1L), list(charToRaw("CC"), charToRaw("AA")))
expect_equal(msg$repeated_bytes,
             list(charToRaw("AA"), charToRaw("bb"), charToRaw("CC")))
expect_error(set(msg, "repeated_bytes", c(1L, 2L), list(charToRaw("XX"), "bad")))
expect_equal(msg$repeated_bytes,
             list(charToRaw("AA"), charToRaw("bb"), charToRaw("CC")))

## Empty index is a clean no-op
set(msg, "repeated_string", integer(0), character(0))
expect_equal(msg$repeated_string, c("a", "B", "C"))
expect_equal(fetch(msg, "repeated_string", integer(0)), character(0))

## NA and out-of-range index validation in R wrappers
expect_error(set(msg, "repeated_string", NA_integer_, "x"), "between 1 and 3")
expect_error(set(msg, "repeated_string", c(1L, NA_integer_), c("x", "y")), "between 1 and 3")
expect_error(fetch(msg, "repeated_string", NA_integer_), "between 1 and 3")
expect_error(set(msg, "repeated_string", 0L, "x"), "between 1 and 3")
expect_error(set(msg, "repeated_string", 4L, "x"), "between 1 and 3")

## Direct .Call C++ bounds and length validation
expect_error(.Call(RProtoBuf:::Message__set_field_values,
                   msg@pointer, "repeated_string", -1L, "x"),
             "out of bounds")
expect_error(.Call(RProtoBuf:::Message__set_field_values,
                   msg@pointer, "repeated_string", 3L, "x"),
             "out of bounds")
expect_error(.Call(RProtoBuf:::Message__set_field_values,
                   msg@pointer, "repeated_string", NA_integer_, "x"),
             "out of bounds")
expect_error(.Call(RProtoBuf:::Message__set_field_values,
                   msg@pointer, "repeated_string", c(0L, 1L), "only-one"),
             "same length")
msg$repeated_foreign_enum <- c("FOREIGN_FOO", "FOREIGN_BAR")
expect_error(.Call(RProtoBuf:::Message__set_field_values,
                   msg@pointer, "repeated_foreign_enum", c(0L, 1L), 4L),
             "same length")
expect_error(.Call(RProtoBuf:::Message__get_field_values,
                   msg@pointer, "repeated_string", -1L),
             "out of bounds")
expect_error(.Call(RProtoBuf:::Message__get_field_values,
                   msg@pointer, "repeated_string", 3L),
             "out of bounds")
expect_error(.Call(RProtoBuf:::Message__get_field_values,
                   msg@pointer, "repeated_string", NA_integer_),
             "out of bounds")

## Cross-pool set() with index > 1L and non-contiguous indices
old_nested_a <- new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 77L)
old_nested_b <- new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 88L)
resetDescriptorPool()
unittest.proto.file <- system.file("tinytest", "data", "unittest.proto",
                                   package = "RProtoBuf")
readProtoFiles(files = unittest.proto.file)

fresh_msg <- new(protobuf_unittest.TestAllTypes)
fresh_msg$repeated_nested_message <- list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 1L),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 2L),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 3L)
)
set(fresh_msg, "repeated_nested_message", 2L, old_nested_a)
expect_equal(vapply(fresh_msg$repeated_nested_message, function(x) x$bb, integer(1)),
             c(1L, 77L, 3L))
set(fresh_msg, "repeated_nested_message", c(3L, 1L), list(old_nested_b, old_nested_a))
expect_equal(vapply(fresh_msg$repeated_nested_message, function(x) x$bb, integer(1)),
             c(77L, 77L, 88L))
