# Copyright 2013 Google Inc.
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

library(RProtoBuf)

#test.message <- function() {
if (!exists("protobuf_unittest.TestAllTypes",
            "RProtoBuf:DescriptorPool")) {
    unittest.proto.file <- system.file("tinytest", "data", "unittest.proto",
                                       package="RProtoBuf")
    readProtoFiles(file=unittest.proto.file)
}
a <- new(protobuf_unittest.TestAllTypes)
a$optionalgroup$a <- 3
expect_equal(a$optionalgroup$a, 3)

a$repeated_nested_message <- list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb=3),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb=4))
expect_equal(a$repeated_nested_message[[1]]$bb, 3)
expect_equal(a$repeated_nested_message[[2]]$bb, 4)

expect_error(a$repeated_nested_message <- list(
    new(protobuf_unittest.ForeignMessage, c=1),
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb=4)))

expect_error(a$repeated_nested_message <- list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb=4),
    new(protobuf_unittest.ForeignMessage, c=1)))

expect_error(a$repeated_nested_message <- list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb=4),
    3))

expect_error(a$repeated_nested_message <- list(
    new(protobuf_unittest.TestAllTypes.NestedMessage, bb=4),
    "foo"))

expect_equal(a$toTextFormat(), "OptionalGroup {\n  a: 3\n}\nrepeated_nested_message {\n  bb: 3\n}\nrepeated_nested_message {\n  bb: 4\n}\n")
expect_equal(a$toDebugString(), a$toString())
expect_equal(a$toString(debug = FALSE), a$toTextFormat())
expect_equal(a$toString(debug = TRUE), a$toDebugString())

## Verify that creating Message objects across entry points uses the cached
## class definition rather than calling methods::getClass() on each allocation.
raw_a <- a$serialize(NULL)
## Warm up S4 generic dispatch caches so only C-level class lookups are counted.
invisible(clone(a))
invisible(protobuf_unittest.TestAllTypes$read(raw_a))
invisible(a$fetch("repeated_nested_message", 1:2))

counter <- new.env(parent = emptyenv())
counter$get_class_calls <- 0L
suppressMessages(trace(
    methods::getClass,
    tracer = function() counter$get_class_calls <- counter$get_class_calls + 1L,
    print = FALSE
))
tryCatch({
    items <- a$repeated_nested_message
    cloned <- clone(a)
    fresh <- new(protobuf_unittest.TestAllTypes)
    parsed <- protobuf_unittest.TestAllTypes$read(raw_a)
    fetched <- a$fetch("repeated_nested_message", 1:2)
}, finally = suppressMessages(untrace(methods::getClass)))
expect_identical(counter$get_class_calls, 0L)
expect_identical(vapply(items, function(item) item$bb, integer(1L)), 3:4)
expect_identical(vapply(fetched, function(item) item$bb, integer(1L)), 3:4)
expect_true(identical(cloned, a))
expect_true(identical(parsed, a))
expect_identical(attr(class(fresh), "package"), "RProtoBuf")
expect_identical(
    items[[1L]],
    new("Message", pointer = items[[1L]]@pointer,
        type = "protobuf_unittest.TestAllTypes.NestedMessage")
)

## Verify a conflicting S4 class named "Message" does not hijack RProtoBuf.
setClass("Message", slots = c(body = "character"), where = .GlobalEnv)
tryCatch({
    shadow_msg <- new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 7L)
    expect_identical(attr(class(shadow_msg), "package"), "RProtoBuf")
    expect_identical(shadow_msg$bb, 7L)
    expect_identical(a$repeated_nested_message[[1L]]$bb, 3L)
}, finally = suppressWarnings(removeClass("Message", where = .GlobalEnv)))
#}
