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

## Messages created before resetDescriptorPool() belong to a different
## DescriptorPool incarnation; merge(), submessage assignment, add(), and set()
## must handle them via wire-format roundtrip instead of aborting in libprotobuf.
old_nested <- new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 7L)
old_msg <- new(
    protobuf_unittest.TestAllTypes,
    optional_int32 = 11L,
    optional_nested_message = old_nested
)
old_person <- new(tutorial.Person, name = "Alice")
old_ext_msg <- new(protobuf_unittest.TestAllExtensions)
old_ext_msg$setExtension(protobuf_unittest.optional_int32_extension, 42L)

resetDescriptorPool()
unittest.proto.file <- system.file("tinytest", "data", "unittest.proto",
                                   package = "RProtoBuf")
readProtoFiles(files = unittest.proto.file)

new_nested <- new(protobuf_unittest.TestAllTypes.NestedMessage, bb = 9L)
new_msg <- new(protobuf_unittest.TestAllTypes, optional_string = "fresh")

expect_false(identical(old_msg$descriptor()@pointer, new_msg$descriptor()@pointer))
expect_false(identical(old_nested$descriptor()@pointer, new_nested$descriptor()@pointer))

merged_old_first <- merge(old_msg, new_msg)
expect_equal(merged_old_first$optional_int32, 11L)
expect_equal(merged_old_first$optional_string, "fresh")
expect_equal(merged_old_first$optional_nested_message$bb, 7L)

merged_new_first <- merge(new_msg, old_msg)
expect_equal(merged_new_first$optional_int32, 11L)
expect_equal(merged_new_first$optional_string, "fresh")
expect_equal(merged_new_first$optional_nested_message$bb, 7L)

## Uninitialized proto2 messages (missing required fields) must roundtrip cleanly.
new_person <- new(tutorial.Person, email = "alice@example.com")
merged_person <- merge(new_person, old_person)
expect_equal(merged_person$name, "Alice")
expect_equal(merged_person$email, "alice@example.com")
expect_false(merged_person$isInitialized())

new_msg$optional_nested_message <- old_nested
expect_equal(new_msg$optional_nested_message$bb, 7L)

new_msg$repeated_nested_message <- old_nested
expect_equal(length(new_msg$repeated_nested_message), 1L)
expect_equal(new_msg$repeated_nested_message[[1L]]$bb, 7L)

old_nested2 <- new(old_nested$descriptor(), bb = 8L)
new_msg$repeated_nested_message <- old_nested2
expect_equal(length(new_msg$repeated_nested_message), 1L)
expect_equal(new_msg$repeated_nested_message[[1L]]$bb, 8L)

## Exercise both overwrite (i = 0) and append (i = 2) with cross-pool elements.
new_msg$repeated_nested_message <- list(old_nested, new_nested, old_nested2)
expect_equal(length(new_msg$repeated_nested_message), 3L)
expect_equal(new_msg$repeated_nested_message[[1L]]$bb, 7L)
expect_equal(new_msg$repeated_nested_message[[2L]]$bb, 9L)
expect_equal(new_msg$repeated_nested_message[[3L]]$bb, 8L)

new_msg$add("repeated_nested_message", old_nested)
new_msg$add("repeated_nested_message", list(old_nested2))
expect_equal(length(new_msg$repeated_nested_message), 5L)
expect_equal(new_msg$repeated_nested_message[[4L]]$bb, 7L)
expect_equal(new_msg$repeated_nested_message[[5L]]$bb, 8L)

set(new_msg, "repeated_nested_message", 1L, old_nested2)
expect_equal(new_msg$repeated_nested_message[[1L]]$bb, 8L)

ext_msg <- new(protobuf_unittest.TestAllExtensions)
ext_msg$setExtension(protobuf_unittest.optional_nested_message_extension, old_nested)
expect_equal(
    ext_msg$getExtension(protobuf_unittest.optional_nested_message_extension)$bb,
    7L
)
ext_msg$setExtension(
    protobuf_unittest.repeated_nested_message_extension,
    list(old_nested, old_nested2)
)
expect_equal(
    length(ext_msg$getExtension(protobuf_unittest.repeated_nested_message_extension)),
    2L
)
merged_ext <- merge(ext_msg, old_ext_msg)
expect_equal(
    merged_ext$getExtension(protobuf_unittest.optional_int32_extension),
    42L
)
expect_equal(
    merged_ext$getExtension(protobuf_unittest.optional_nested_message_extension)$bb,
    7L
)

expect_error(merge(old_msg, new_nested))
expect_error(new_msg$optional_nested_message <- old_msg)
expect_error(
    .Call(RProtoBuf:::Message__merge, old_msg@pointer, new_nested@pointer),
    "wrong message type"
)
#}
