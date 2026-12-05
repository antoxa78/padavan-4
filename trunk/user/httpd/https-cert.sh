#!/bin/sh

if [ ! -x /usr/bin/openssl ] && [ ! -x /opt/bin/openssl ]; then
  echo "Unable to find the 'openssl' executable!" >&2
  echo "Please install 'openssl-util' package from Entware." >&2
  exit 1
fi

umask 0022

DH_GEN=0
DH_BITS=2048
RSA_BITS=2048
CA_DAYS=3653
CERT_DAYS=365
DSTDIR=/etc/storage/https
SSL_EXT_FILE=/etc/ssl/openssl_ext2.cnf
ECPARAM=ecparam.pem

func_help() {
  local BOLD="echo -ne \\033[1m"
  local NORM="echo -ne \\033[0m"
  echo "Create self-signed certificate for HTTP SSL server." >&2
  echo >&2
  echo "`$BOLD`Usage:`$NORM`" >&2
  echo "    $0 -n `$BOLD`common_name`$NORM` [ -b `$BOLD`rsa_bits/ec_name`$NORM` ] [ -d `$BOLD`days_valid`$NORM` ] [ -p {DH} ]" >&2
  echo >&2
  echo "`$BOLD`Example:`$NORM`" >&2
  echo "    $0 -n myname.no-ip.com -b 2048 -d 30" >&2
  echo >&2
  echo "`$BOLD`Defaults:`$NORM`"
  echo "    rsa_bits=`$BOLD`$RSA_BITS`$NORM`, days_valid=`$BOLD`$CERT_DAYS`$NORM`" >&2
  echo >&2
  exit 1
}

echo_done() {
  echo -e " *\033[60G [ done ]"
}

echo_process() {
  printf ' + %s\r' "$*"
}

is_cn_valid() {
  # RFC 1034 (https://tools.ietf.org/html/rfc1034#section-3.5)
  if [ -n "`echo $1 | sed 's/^[a-zA-Z][0-9a-zA-z\.-]\{1,253\}[0-9a-zA-Z]$//'`" ] ; then
    return 1
  fi
  for i in  `echo $1 | sed 's/\./ /g'` ; do
    if [ `echo -n $i | wc -c` -gt 63 ] ; then
      return 1
    fi
  done
  return 0
}

create_cert() {
  [ -z "$CN" ] && func_help
  case "$RSA_BITS" in
    *[!0-9]*) ;;
    *) [ "$RSA_BITS" -ge 2048 ] || {
         echo "Error: RSA keys must be at least 2048 bits" >&2
         return 1
       } ;;
  esac
  if ! is_cn_valid $CN ; then
     echo >&2
     echo "Warning: $CN is not a valid host name." >&2
     echo >&2
  fi

  [ -d $DSTDIR ] || mkdir -m 755 -p $DSTDIR
  if ! cd $DSTDIR ; then
    echo "Error: can't cd to $DSTDIR" >&2
    return 1
  fi

  # Refuse to generate certificates with a legacy digest.
  local DGST_ALG
  DGST_ALG="-sha256"
  openssl list -digest-commands 2>/dev/null | grep -q 'sha256' || {
    echo "Error: this OpenSSL build does not support SHA-256" >&2
    return 1
  }

  rm -f $SSL_EXT_FILE
  local SAN_CN
  if echo "$CN" | grep -qE '^[0-9]{1,3}(\.[0-9]{1,3}){3}$'; then
    SAN_CN="IP:${CN}"
  else
    SAN_CN="DNS:${CN}"
  fi
  cat > $SSL_EXT_FILE << EOF
[ server ]
basicConstraints=CA:FALSE
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid,issuer:always
extendedKeyUsage=serverAuth,clientAuth
keyUsage=critical,digitalSignature,keyEncipherment
subjectAltName=${SAN_CN},DNS:my.router
EOF

  local C_PARAM="rsa:${RSA_BITS}"
  if echo $RSA_BITS | grep -q '^[bpsw]'; then
    openssl ecparam -name "$RSA_BITS" -out "$ECPARAM"
    C_PARAM="ec:$ECPARAM"
  fi

  echo_process "Creating CA"
  openssl req -nodes -x509 -days $CA_DAYS -newkey $C_PARAM \
            -outform PEM -out ca.crt -keyout ca.key \
            $DGST_ALG -subj "/CN=HTTPS CA" >/dev/null 2>&1
  chmod 600 ca.key
  echo_done

  echo_process "Creating certificate request"
  openssl req -nodes -days $CERT_DAYS -newkey $C_PARAM \
            -outform PEM -out server.csr -keyout server.key \
            $DGST_ALG -subj "/CN=$CN" >/dev/null 2>&1
  chmod 600 server.key
  echo_done

  echo_process "Signing request"
  openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
               -clrext -out server.crt $DGST_ALG -extfile $SSL_EXT_FILE \
               -days $CERT_DAYS -extensions server >/dev/null 2>&1
  rm -f server.csr
  echo_done

  if [ $DH_GEN -eq 1 ] ; then
    echo_process "Creating DH Parameters (may take long time, be patient)"
    openssl dhparam -out dh1024.pem $DH_BITS >/dev/null 2>&1
    echo_done
  fi

  [ -f "$ECPARAM" ] && rm -f "$DSTDIR/$ECPARAM"
  rm -f ca.srl
}

while [ $# -gt 0 ] ; do
  case "$1" in
    -n) CN="$2" ; shift 2 ;;
    -b) RSA_BITS=$2 ; shift 2 ;;
    -d) CERT_DAYS=$2 ; shift 2 ;;
    -p) DH_GEN=1 ; shift 1 ;;
     *) func_help ; ;;
  esac
done

create_cert

exit $?
