# Copyright 2026 Michael Chirico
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

local({
    tmp_in <- tempfile()
    tmp_out <- tempfile()
    tmp_con_out <- tempfile()
    on.exit(unlink(c(tmp_in, tmp_out, tmp_con_out)), add = TRUE)
    writeBin(as.raw(1:4), tmp_in)

    con_in <- file(tmp_in, open = "rb")
    on.exit(close(con_in), add = TRUE, after = FALSE)
    con_out <- file(tmp_con_out, open = "wb")
    on.exit(close(con_out), add = TRUE, after = FALSE)

    book <- new(
        tutorial.AddressBook,
        person = list(
            new(tutorial.Person, id = 1L, name = "a"),
            new(tutorial.Person, id = 2L, name = "b")
        )
    )
    d <- P("tutorial.Person")
    e <- P("tutorial.Person.PhoneType")
    svc <- fileDescriptor(P("rprotobuf.HelloWorldRequest"))$HelloWorldService

    objs <- list(
        ArrayInputStream = ArrayInputStream(as.raw(1:4)),
        ArrayOutputStream = ArrayOutputStream(16L),
        ConnectionInputStream = ConnectionInputStream(con_in),
        ConnectionOutputStream = ConnectionOutputStream(con_out),
        Descriptor = d,
        EnumDescriptor = e,
        EnumValueDescriptor = value(e, 1L),
        FieldDescriptor = d$email,
        FileDescriptor = fileDescriptor(d),
        FileInputStream = FileInputStream(tmp_in, -1L, TRUE),
        FileOutputStream = FileOutputStream(tmp_out, -1L, TRUE),
        Message = book$person[[1L]],
        MethodDescriptor = method(svc, 1L),
        ServiceDescriptor = svc
    )

    expect_identical(
        lapply(objs, class),
        setNames(
            lapply(names(objs), structure, package = "RProtoBuf"),
            names(objs)
        )
    )
    expect_identical(
        objs$Message,
        new("Message", pointer = objs$Message@pointer, type = "tutorial.Person")
    )

    ## Verify conflicting S4 classes in .GlobalEnv do not trigger cache
    ## ambiguity messages or hijack RProtoBuf's cached class definitions.
    setClass("Message", slots = c(body = "character"), where = .GlobalEnv)
    setClass("Descriptor", slots = c(foo = "integer"), where = .GlobalEnv)
    tryCatch({
        msgs <- character()
        withCallingHandlers({
            shadow_desc <- P("tutorial.Person")
            shadow_msg <- new(shadow_desc, id = 3L, name = "c")
            items <- book$person
        }, message = function(m) {
            msgs <<- c(msgs, conditionMessage(m))
            invokeRestart("muffleMessage")
        })
        expect_identical(msgs, character())
        expect_identical(class(shadow_desc), structure("Descriptor", package = "RProtoBuf"))
        expect_identical(class(shadow_msg), structure("Message", package = "RProtoBuf"))
        expect_identical(shadow_msg$name, "c")
        expect_identical(vapply(items, function(p) p$name, character(1L)), c("a", "b"))
    }, finally = suppressWarnings({
        removeClass("Message", where = .GlobalEnv)
        removeClass("Descriptor", where = .GlobalEnv)
    }))
})
