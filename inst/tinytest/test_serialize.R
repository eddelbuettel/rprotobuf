## -*- indent-tabs-mode: nil; tab-width: 4; show-trailing-whitespace: t; c-indent-level: 4; c-basic-offset: 4; -*-
##  Copyright 2012 Google Inc. All Rights Reserved.
##  Author: Murray Stokely
##
##  This program is free software; you can redistribute it and/or
##  modify it under the terms of the GNU General Public License
##  as published by the Free Software Foundation; either version 2
##  of the License, or (at your option) any later version.
##
##  This program is distributed in the hope that it will be useful,
##  but WITHOUT ANY WARRANTY; without even the implied warranty of
##  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
##  GNU General Public License for more details.
##
##  You should have received a copy of the GNU General Public License
##  along with this program; if not, write to the Free Software
##  Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

library(RProtoBuf)

# this is executed before each test function
#.setUp <- function() {
if (!exists("tutorial.Person", "RProtoBuf:DescriptorPool")) {
    protofile <- system.file("proto", "addressbook.proto", package = "RProtoBuf")
    readProtoFiles(file = protofile)
}
#}

#test.arrayinputstream <- function() {
# Note: This class is experimental, and some parts of the design
# may need to change, but this works now.
stream <- ArrayInputStream(as.raw(0:10))
expect_equal(stream$ReadRaw(5), as.raw(0:4))

stringstream <- ArrayInputStream(as.raw(c(0x74, 0x65, 0x73, 0x74, 0x69, 0x6e, 0x67)))
expect_equal(stringstream$ReadString(as.integer(7)), "testing")

intstream <- ArrayInputStream(as.raw(c(0x9e, 0xa7, 0x05)))
expect_equal(intstream$ReadVarint32(), 86942)
#}

#test.encoding <- function() {
if (!exists("protobuf_encoding_test.Test1",
            "RProtoBuf:DescriptorPool")) {
    unittest.proto.file <- system.file("tinytest", "data", "encoding.proto",
                                       package="RProtoBuf")
    readProtoFiles(file=unittest.proto.file)
}

## Encoding examples from https://protobuf.dev/docs/encoding
test1 <- new(protobuf_encoding_test.Test1)
test1$a <- 150
expect_identical(test1$serialize(NULL), as.raw(c(0x08,0x96,0x01)))

test2 <- new(protobuf_encoding_test.Test2)
test2$b <- "testing"
expect_identical(test2$serialize(NULL),
               as.raw(c(0x12, 0x07, 0x74, 0x65, 0x73, 0x74, 0x69, 0x6e, 0x67)))

test3 <- new(protobuf_encoding_test.Test3)
test3$c$a <- 150
expect_identical(test3$serialize(NULL),
               as.raw(c(0x1a, 0x03, 0x08, 0x96, 0x01)))

test4 <- new(protobuf_encoding_test.Test4)
test4$d <- c(3, 270, 86942)
expect_identical(test4$serialize(NULL),
               as.raw(c(0x22, 0x06, 0x03, 0x8e, 0x02, 0x9e, 0xa7, 0x05)))
#}

#test.serialize <- function() {
person <- new(tutorial.Person)

expect_true(!person$isInitialized())
expect_error(serialize(person, NULL))
             #"Uninitialized object should fail to serialize.")
person$id <- 1
expect_error(serialize(person, NULL))
             #"Uninitialized object should fail to serialize.")
person$name <- "Murray"

expect_true(person$isInitialized())
expect_true(length(serialize(person, NULL)) > 1)

## Verify all concrete stream S4 classes use cached class definitions rather
## than calling methods::getClass() on each allocation.
local({
    tmp_in <- tempfile()
    tmp_out <- tempfile()
    tmp_con_out <- tempfile()
    on.exit(unlink(c(tmp_in, tmp_out, tmp_con_out)), add = TRUE)
    writeBin(as.raw(1:4), tmp_in)

    ## Warm up S4 generic dispatch caches for stream constructors.
    local({
        invisible(ArrayInputStream(as.raw(1:4)))
        invisible(ArrayOutputStream(16L))
        invisible(FileInputStream(tmp_in, -1L, TRUE))
        invisible(FileOutputStream(tmp_out, -1L, TRUE))
        con_in0 <- file(tmp_in, open = "rb")
        on.exit(close(con_in0), add = TRUE)
        invisible(ConnectionInputStream(con_in0))
        con_out0 <- file(tmp_con_out, open = "wb")
        on.exit(close(con_out0), add = TRUE)
        invisible(ConnectionOutputStream(con_out0))
    })

    con_in <- file(tmp_in, open = "rb")
    on.exit(close(con_in), add = TRUE, after = FALSE)
    con_out <- file(tmp_con_out, open = "wb")
    on.exit(close(con_out), add = TRUE, after = FALSE)

    counter <- new.env(parent = emptyenv())
    counter$get_class_calls <- 0L
    suppressMessages(trace(
        methods::getClass,
        tracer = function() counter$get_class_calls <- counter$get_class_calls + 1L,
        print = FALSE
    ))
    tryCatch({
        ais <- ArrayInputStream(as.raw(1:4))
        aos <- ArrayOutputStream(16L)
        fis <- FileInputStream(tmp_in, -1L, TRUE)
        fos <- FileOutputStream(tmp_out, -1L, TRUE)
        cis <- ConnectionInputStream(con_in)
        cos <- ConnectionOutputStream(con_out)
    }, finally = suppressMessages(untrace(methods::getClass)))

    expect_identical(counter$get_class_calls, 0L)
    expect_identical(attr(class(ais), "package"), "RProtoBuf")
    expect_identical(attr(class(aos), "package"), "RProtoBuf")
    expect_identical(attr(class(fis), "package"), "RProtoBuf")
    expect_identical(attr(class(fos), "package"), "RProtoBuf")
    expect_identical(attr(class(cis), "package"), "RProtoBuf")
    expect_identical(attr(class(cos), "package"), "RProtoBuf")
})
#}
