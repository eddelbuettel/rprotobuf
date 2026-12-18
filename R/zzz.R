
.initS4ClassCache <- function(ns) {
    classes <- c(
        "EnumValueDescriptor",
        "Descriptor",
        "FileDescriptor",
        "FieldDescriptor",
        "ServiceDescriptor",
        "MethodDescriptor",
        "EnumDescriptor",
        "Message",
        "ArrayOutputStream",
        "ArrayInputStream",
        "FileInputStream",
        "ConnectionInputStream",
        "FileOutputStream",
        "ConnectionOutputStream"
    )
    defs <- lapply(classes, methods::getClassDef, where = ns, inherits = FALSE)
    names(defs) <- classes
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
