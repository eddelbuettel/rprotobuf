
.initS4ClassCache <- function(ns) {
    # Radix sort uses locale-independent ASCII order to match RPB_S4_CLASSES in C++,
    # letting init_s4_class_cache() validate and store the concrete classes in one pass.
    classes <- sort(methods::getClasses(where = ns, inherits = FALSE), method = "radix")
    defs <- lapply(classes, methods::getClassDef, where = ns, inherits = FALSE)
    keep <- !vapply(defs, function(d) isTRUE(d@virtual), logical(1L))
    defs <- defs[keep]
    names(defs) <- classes[keep]
    .Call(init_s4_class_cache, defs)
}

.onLoad <- function(libname, pkgname ){
    .initS4ClassCache(asNamespace(pkgname))
    ##minversion <- packageDescription(pkgname, lib.loc=libname)$MinimumLibProtoVersion
    ##minversion <- as.integer( gsub( "[[:space:]]+", "", minversion ) )
    ##.Call(check_libprotobuf_version, minversion)
    readProtoFiles2( protoPath=system.file( "proto", package=pkgname, lib.loc=libname ) )
    attachDescriptorPool( pos = length(search()) )
    options("RProtoBuf.int64AsString" = FALSE)
    #if( exists( ".httpd.handlers.env", asNamespace( "tools" ) ) ){
    #    e <- tools:::.httpd.handlers.env
    #    e[["RProtoBuf"]] <- RProtoBuf.http.handler
    #}
    .RProtoBuf_libname <<- libname
}

.onAttach <- function(libname, pkgName) {
    if (interactive()) {
        packageStartupMessage("RProtoBuf ", packageVersion("RProtoBuf"),
                              " using Protocol Buffers library version ",
                              format(getProtobufLibVersion(TRUE)), ".")
    }
}
