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

    book <- new(
        tutorial.AddressBook,
        person = list(
            new(tutorial.Person, id = 1L, name = "a"),
            new(tutorial.Person, id = 2L, name = "b")
        )
    )

    make_all <- function() {
        con_in <- file(tmp_in, open = "rb")
        on.exit(close(con_in), add = TRUE)
        con_out <- file(tmp_con_out, open = "wb")
        on.exit(close(con_out), add = TRUE)

        d <- P("tutorial.Person")
        e <- P("tutorial.Person.PhoneType")
        svc <- fileDescriptor(P("rprotobuf.HelloWorldRequest"))$HelloWorldService

        list(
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
    }

    ## Warm up S4 generic dispatch caches so only C-level class lookups count.
    invisible(make_all())

    counter <- new.env(parent = emptyenv())
    counter$n <- 0L
    suppressMessages(trace(
        methods::getClass,
        tracer = function() counter$n <- counter$n + 1L,
        print = FALSE
    ))
    objs <- tryCatch(
        make_all(),
        finally = suppressMessages(untrace(methods::getClass))
    )

    expect_identical(counter$n, 0L)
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

    ## Verify a conflicting S4 class named "Message" does not trigger cache
    ## ambiguity messages or hijack RProtoBuf's cached class definition.
    setClass("Message", slots = c(body = "character"), where = .GlobalEnv)
    tryCatch({
        msgs <- character()
        withCallingHandlers({
            shadow_msg <- new(tutorial.Person, id = 3L, name = "c")
            items <- book$person
        }, message = function(m) {
            msgs <<- c(msgs, conditionMessage(m))
            invokeRestart("muffleMessage")
        })
        expect_identical(msgs, character())
        expect_identical(class(shadow_msg), structure("Message", package = "RProtoBuf"))
        expect_identical(shadow_msg$name, "c")
        expect_identical(vapply(items, function(p) p$name, character(1L)), c("a", "b"))
    }, finally = suppressWarnings(removeClass("Message", where = .GlobalEnv)))
})
