// rprotobuf.h: R/C++ interface class library
//
// Copyright (C) 2009-2012 Dirk Eddelbuettel and Romain Francois
// Copyright (C) 2012-2013 Dirk Eddelbuettel, Romain Francois and Murray Stokely
//
// This file is part of RProtoBuf.
//
// RProtoBuf is free software: you can redistribute it and/or modify it
// under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 2 of the License, or
// (at your option) any later version.
//
// RProtoBuf is distributed in the hope that it will be useful, but
// WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with RProtoBuf.  If not, see <http://www.gnu.org/licenses/>.

#ifndef RPROTOBUF_H
#define RPROTOBUF_H

// TODO(mstokely): should we check if this header is available?
#include <fcntl.h>
#include <string.h>  // for strerror
#include <unistd.h>  // g++-4.7 wants this
#include <cstdint>
#include <memory>
#include <string>    // for string
#include <string_view>
#include <vector>
// O_BINARY does not exist on Unix/Linux, since there is no distinction
// between text mode and binary mode files there, but if we ever got
// this code running on Windows this would be needed.
#ifndef O_BINARY
#define O_BINARY 0
#endif

#include <google/protobuf/descriptor.h>
#include <google/protobuf/compiler/importer.h>
#include <google/protobuf/dynamic_message.h>
#include <google/protobuf/message.h>
#include <google/protobuf/io/zero_copy_stream_impl.h>
#include <google/protobuf/io/coded_stream.h>
#include <google/protobuf/service.h>
#include <google/protobuf/descriptor.pb.h>
#include <google/protobuf/text_format.h>

#if GOOGLE_PROTOBUF_VERSION >= 3000000
#include <google/protobuf/util/json_util.h>
#define PROTOBUF_JSON_UTIL
#endif

namespace GPB = google::protobuf;

#define R_NO_REMAP

/* we need to read and write to connections */
#define NEED_CONNECTION_PSTREAMS

#include <RcppCommon.h>

RCPP_ENUM_TRAITS(GPB::FieldDescriptor::Label)
RCPP_ENUM_TRAITS(GPB::FieldDescriptor::CppType)
RCPP_ENUM_TRAITS(GPB::FieldDescriptor::Type)

#include <Rcpp.h>

#include <Rdefines.h>
#include <Rversion.h>
#if R_VERSION < R_Version(4,6,0)
#include <R_ext/Callbacks.h>
#else
#include <R_ext/ObjectTable.h>
#endif


/* uncomment for debugging */
// #define RPB_DEBUG

#ifdef RPB_DEBUG
#define RPB_DEBUG_BEGIN(__WHAT__) Rprintf("<" #__WHAT__ ">\n");
#define RPB_DEBUG_END(__WHAT__) Rprintf("</" #__WHAT__ ">\n");
#else
#define RPB_DEBUG_BEGIN(__WHAT__)
#define RPB_DEBUG_END(__WHAT__)

#endif

// #define FIN_DBG(ptr, CLAZZ)
// #define FIN_DBG(ptr, CLAZZ) Rprintf( "RProtoBuf finalizing %s (%p)\n", CLAZZ,
// ptr )

#ifdef RPB_DEBUG
#define PRINT_DEBUG_INFO(name, o)                    \
    Rprintf("     %s [%d] =     ", name, TYPEOF(o)); \
    Rf_PrintValue(o);
#else
#define PRINT_DEBUG_INFO(name, o)
#endif

#define RPROTOBUF_LOOKUP 24
// #define LOOKUP_DEBUG

/* FIXME : quick hack because just using TRUE and FALSE did not work in
 * lookup.cpp */
#define _TRUE_ (Rboolean) TRUE
#define _FALSE_ (Rboolean) FALSE

#define GET_MESSAGE_POINTER_FROM_XP(xp) (GPB::Message*) R_ExternalPtrAddr(xp)
#define GET_MESSAGE_POINTER_FROM_S4(m) (GPB::Message*) R_ExternalPtrAddr(GET_SLOT(m, Rf_install("pointer")))

#define GET_DESCRIPTOR_POINTER_FROM_XP(xp) (GPB::Descriptor*) R_ExternalPtrAddr(xp)
#define GET_DESCRIPTOR_POINTER_FROM_S4(m) (GPB::Descriptor*) R_ExternalPtrAddr(GET_SLOT(m, Rf_install("pointer")))

#define GET_FIELD_DESCRIPTOR_POINTER_FROM_XP(xp) (GPB::FieldDescriptor*) R_ExternalPtrAddr(xp)
#define GET_FIELD_DESCRIPTOR_POINTER_FROM_S4(m) (GPB::FieldDescriptor*) R_ExternalPtrAddr(GET_SLOT(m, Rf_install("pointer")))

#define GET_ENUM_VALUE_DESCRIPTOR_POINTER_FROM_XP(xp) (GPB::EnumValueDescriptor*) R_ExternalPtrAddr(xp)
#define GET_ENUM_VALUE_DESCRIPTOR_POINTER_FROM_S4(m) (GPB::EnumValueDescriptor*) R_ExternalPtrAddr(GET_SLOT(m, Rf_install("pointer")))

#define COPYSTRING(s) s
#define THROW_SOCKET_ERROR(message) Rcpp::stop("%s : %s", message, strerror(sockerrno))

#define XPP R_ExternalPtrAddr

namespace rprotobuf {

#define RPB_S4_CLASSES(X)      \
    X(ArrayInputStream)        \
    X(ArrayOutputStream)       \
    X(ConnectionInputStream)   \
    X(ConnectionOutputStream)  \
    X(Descriptor)              \
    X(EnumDescriptor)          \
    X(EnumValueDescriptor)     \
    X(FieldDescriptor)         \
    X(FileDescriptor)          \
    X(FileInputStream)         \
    X(FileOutputStream)        \
    X(Message)                 \
    X(MethodDescriptor)        \
    X(ServiceDescriptor)

enum class S4Class {
#define RPB_S4_ENUM_ENTRY(NAME) NAME,
    RPB_S4_CLASSES(RPB_S4_ENUM_ENTRY)
#undef RPB_S4_ENUM_ENTRY
    Count
};

/* in rprotobuf.cpp */
SEXP new_s4_object(S4Class);
RcppExport SEXP init_s4_class_cache(SEXP);
extern "C" void release_s4_class_cache(void);
GPB::Message* PROTOTYPE(const GPB::Descriptor*);
GPB::Message* CLONE(const GPB::Message*);
RcppExport SEXP do_dollar_Descriptor(SEXP, SEXP);
RcppExport SEXP newProtoMessage(SEXP);
RcppExport SEXP getProtobufDescriptor(SEXP);
RcppExport SEXP getExtensionDescriptor(SEXP);
RcppExport SEXP readProtoFiles_cpp(SEXP, SEXP);
RcppExport Rboolean isMessage(SEXP, std::string_view);
RcppExport GPB::FieldDescriptor* getFieldDescriptor(const GPB::Message*, SEXP);
std::unique_ptr<GPB::Message> convertMessageForDescriptor(const GPB::Descriptor* dst_desc,
                                                          const GPB::Message& src,
                                                          const char* action);
std::vector<std::unique_ptr<GPB::Message>> convertMessageListForDescriptor(
    const GPB::Descriptor* dst_desc, SEXP values, R_xlen_t n, const char* action);
void mergeMessage(GPB::Message* dst, const GPB::Message& src);

/* in extractors.cpp */
RcppExport SEXP getMessageField(SEXP, SEXP);
RcppExport SEXP extractFieldAsSEXP(const Rcpp::XPtr<GPB::Message>&, const GPB::FieldDescriptor*);

/* in lookup.cpp */
RcppExport SEXP newProtocolBufferLookup(SEXP);

/* in mutators.cpp */
RcppExport SEXP setMessageField(SEXP, SEXP, SEXP);
int GET_int(SEXP, int);
double GET_double(SEXP, int);
float GET_float(SEXP, int);
int32_t GET_int32(SEXP, R_xlen_t);
int64_t GET_int64(SEXP, R_xlen_t);
uint32_t GET_uint32(SEXP, R_xlen_t);
uint64_t GET_uint64(SEXP, R_xlen_t);
bool GET_bool(SEXP, R_xlen_t);
std::string GET_stdstring(SEXP, R_xlen_t);
std::string GET_bytes(SEXP, R_xlen_t);
void CHECK_values_for_enum(const GPB::FieldDescriptor*, SEXP);
void CHECK_messages(const GPB::FieldDescriptor*, SEXP);

/* in wrapper_ServiceDescriptor.cpp */
RcppExport SEXP ServiceDescriptor__length(SEXP);
RcppExport SEXP ServiceDescriptor__method_count(SEXP);
RcppExport SEXP ServiceDescriptor__getMethodByIndex(SEXP, SEXP);
RcppExport SEXP ServiceDescriptor__getMethodByName(SEXP, SEXP);

/* in streams.cpp */
void ZeroCopyInputStreamWrapper_finalizer(SEXP);
void ZeroCopyOutputStreamWrapper_finalizer(SEXP);

RcppExport SEXP ZeroCopyInputStream_Next(SEXP);
RcppExport SEXP ZeroCopyInputStream_BackUp(SEXP, SEXP);
RcppExport SEXP ZeroCopyInputStream_ByteCount(SEXP);
RcppExport SEXP ZeroCopyInputStream_Skip(SEXP, SEXP);
RcppExport SEXP ZeroCopyInputStream_ReadRaw(SEXP, SEXP);
RcppExport SEXP ZeroCopyInputStream_ReadString(SEXP, SEXP);
RcppExport SEXP ZeroCopyInputStream_ReadVarint32(SEXP);
RcppExport SEXP ZeroCopyInputStream_ReadVarint64(SEXP);
RcppExport SEXP ZeroCopyInputStream_ReadLittleEndian32(SEXP);
RcppExport SEXP ZeroCopyInputStream_ReadLittleEndian64(SEXP);

RcppExport SEXP ZeroCopyOutputStream_Next(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_BackUp(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_ByteCount(SEXP);
RcppExport SEXP ZeroCopyOutputStream_WriteRaw(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_WriteString(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_WriteLittleEndian32(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_WriteLittleEndian64(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_WriteVarint32(SEXP, SEXP);
RcppExport SEXP ZeroCopyOutputStream_WriteVarint64(SEXP, SEXP);

RcppExport SEXP FileOutputStream_new(SEXP, SEXP, SEXP);
RcppExport SEXP FileOutputStream_Close(SEXP);
RcppExport SEXP FileOutputStream_Flush(SEXP);
RcppExport SEXP FileOutputStream_GetErrno(SEXP);
RcppExport SEXP FileOutputStream_SetCloseOnDelete(SEXP, SEXP);

RcppExport SEXP FileInputStream_new(SEXP, SEXP, SEXP);
RcppExport SEXP FileInputStream_Close(SEXP);
RcppExport SEXP FileInputStream_GetErrno(SEXP);
RcppExport SEXP FileInputStream_SetCloseOnDelete(SEXP, SEXP);

RcppExport SEXP ConnectionInputStream_new(SEXP, SEXP);

RcppExport SEXP ConnectionOutputStream_new(SEXP, SEXP);

/**
 * simple class that wraps together a ZeroCopyOutputStream
 * and its associated CodedOutputStream. Since we don't expose
 * CodedOutputStream at the R level, this allows to keep only one such
 * object with each ZeroCopyOutputStream
 */
class ZeroCopyOutputStreamWrapper {
   public:
    ZeroCopyOutputStreamWrapper(GPB::io::ZeroCopyOutputStream* stream);
    ~ZeroCopyOutputStreamWrapper();

    GPB::io::ZeroCopyOutputStream* get_stream();
    GPB::io::CodedOutputStream* get_coded_stream();

   private:
    GPB::io::ZeroCopyOutputStream* stream;
    GPB::io::CodedOutputStream* coded_stream;
};

/**
 * simple class that wraps together a ZeroCopyInputStream
 * and its associated CodedInputStream. Since we don't expose
 * CodedInputStream at the R level, this allows to keep only one such
 * object with each zero copy input stream
 */
class ZeroCopyInputStreamWrapper {
   public:
    ZeroCopyInputStreamWrapper(GPB::io::ZeroCopyInputStream* stream);
    ~ZeroCopyInputStreamWrapper();

    GPB::io::ZeroCopyInputStream* get_stream();
    GPB::io::CodedInputStream* get_coded_stream();

   private:
    GPB::io::ZeroCopyInputStream* stream;
    GPB::io::CodedInputStream* coded_stream;
};

}  // namespace rprotobuf

#include "S4_classes.h"
#include "RconnectionCopyingInputStream.h"

#define GET_ZCIS(xp) ((ZeroCopyInputStreamWrapper*)XPP(xp))->get_stream()
#define GET_CIS(xp) ((ZeroCopyInputStreamWrapper*)XPP(xp))->get_coded_stream()
#define GET_FIS(xp) (GPB::io::FileInputStream*)((ZeroCopyInputStreamWrapper*)XPP(xp))->get_stream()

#define GET_ZCOS(xp) ((ZeroCopyOutputStreamWrapper*)XPP(xp))->get_stream()
#define GET_COS(xp) ((ZeroCopyOutputStreamWrapper*)XPP(xp))->get_coded_stream()
#define GET_FOS(xp) \
    (GPB::io::FileOutputStream*)((ZeroCopyOutputStreamWrapper*)XPP(xp))->get_stream()

#endif
