import * as $request from "../../../gleam_http/gleam/http/request.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $decode from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { None, Some } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import { Ok, Error, CustomType as $CustomType } from "../../gleam.mjs";
import * as $substrate from "../../untethered/substrate.mjs";

export class MissingSignature extends $CustomType {}
export const Denied$MissingSignature$const = new MissingSignature();
export const Denied$MissingSignature = () => Denied$MissingSignature$const;
export const Denied$isMissingSignature = (value) =>
  value instanceof MissingSignature;

export class DecodeError extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Denied$DecodeError = ($0) => new DecodeError($0);
export const Denied$isDecodeError = (value) => value instanceof DecodeError;
export const Denied$DecodeError$0 = (value) => value[0];

export class InvalidSequence extends $CustomType {}
export const Denied$InvalidSequence$const = new InvalidSequence();
export const Denied$InvalidSequence = () => Denied$InvalidSequence$const;
export const Denied$isInvalidSequence = (value) =>
  value instanceof InvalidSequence;

export class MissingPrevious extends $CustomType {}
export const Denied$MissingPrevious$const = new MissingPrevious();
export const Denied$MissingPrevious = () => Denied$MissingPrevious$const;
export const Denied$isMissingPrevious = (value) =>
  value instanceof MissingPrevious;

export class UnexpectedPrevious extends $CustomType {}
export const Denied$UnexpectedPrevious$const = new UnexpectedPrevious();
export const Denied$UnexpectedPrevious = () => Denied$UnexpectedPrevious$const;
export const Denied$isUnexpectedPrevious = (value) =>
  value instanceof UnexpectedPrevious;

export class WrongSequence extends $CustomType {}
export const Denied$WrongSequence$const = new WrongSequence();
export const Denied$WrongSequence = () => Denied$WrongSequence$const;
export const Denied$isWrongSequence = (value) => value instanceof WrongSequence;

export class IncorrectPrevious extends $CustomType {}
export const Denied$IncorrectPrevious$const = new IncorrectPrevious();
export const Denied$IncorrectPrevious = () => Denied$IncorrectPrevious$const;
export const Denied$isIncorrectPrevious = (value) =>
  value instanceof IncorrectPrevious;

export class UnauthorizedKey extends $CustomType {}
export const Denied$UnauthorizedKey$const = new UnauthorizedKey();
export const Denied$UnauthorizedKey = () => Denied$UnauthorizedKey$const;
export const Denied$isUnauthorizedKey = (value) =>
  value instanceof UnauthorizedKey;

export class IncorrectSignature extends $CustomType {}
export const Denied$IncorrectSignature$const = new IncorrectSignature();
export const Denied$IncorrectSignature = () => Denied$IncorrectSignature$const;
export const Denied$isIncorrectSignature = (value) =>
  value instanceof IncorrectSignature;

export class DoesNotHavePermission extends $CustomType {}
export const Denied$DoesNotHavePermission$const = new DoesNotHavePermission();
export const Denied$DoesNotHavePermission = () =>
  Denied$DoesNotHavePermission$const;
export const Denied$isDoesNotHavePermission = (value) =>
  value instanceof DoesNotHavePermission;

export class InvalidSignatorySequence extends $CustomType {}
export const Denied$InvalidSignatorySequence$const =
  new InvalidSignatorySequence();
export const Denied$InvalidSignatorySequence = () =>
  Denied$InvalidSignatorySequence$const;
export const Denied$isInvalidSignatorySequence = (value) =>
  value instanceof InvalidSignatorySequence;

export function denied_status_code(reason) {
  if (reason instanceof MissingSignature) {
    return 401;
  } else if (reason instanceof DecodeError) {
    return 400;
  } else if (reason instanceof InvalidSequence) {
    return 400;
  } else if (reason instanceof MissingPrevious) {
    return 400;
  } else if (reason instanceof UnexpectedPrevious) {
    return 400;
  } else if (reason instanceof WrongSequence) {
    return 422;
  } else if (reason instanceof IncorrectPrevious) {
    return 422;
  } else if (reason instanceof UnauthorizedKey) {
    return 403;
  } else if (reason instanceof IncorrectSignature) {
    return 403;
  } else if (reason instanceof DoesNotHavePermission) {
    return 403;
  } else {
    return 403;
  }
}

export function denied_reason(reason) {
  if (reason instanceof MissingSignature) {
    return "missing_signature";
  } else if (reason instanceof DecodeError) {
    return "decode_error";
  } else if (reason instanceof InvalidSequence) {
    return "invalid_sequence";
  } else if (reason instanceof MissingPrevious) {
    return "missing_previous";
  } else if (reason instanceof UnexpectedPrevious) {
    return "unexpected_previous";
  } else if (reason instanceof WrongSequence) {
    return "wrong_sequence";
  } else if (reason instanceof IncorrectPrevious) {
    return "incorrect_previous";
  } else if (reason instanceof UnauthorizedKey) {
    return "unauthorized_key";
  } else if (reason instanceof IncorrectSignature) {
    return "incorrect_signature";
  } else if (reason instanceof DoesNotHavePermission) {
    return "does_not_have_permission";
  } else {
    return "invalid_signatory_sequence";
  }
}

/**
 * Check that the bytes represent a valid entry.
 * Pass in the content decoder for your protocol
 * 
 * 1. Checks payload is a valid JSON entry.
 * 2. Checks sequence is 1 and previous is null.
 * 3. Checks sequence is > 1 and previous is not null.
 */
export function validate_payload(bytes, decoder) {
  return $result.try$(
    (() => {
      let $ = $json.parse_bits(bytes, decoder);
      if ($ instanceof Ok) {
        return $;
      } else {
        let reason = $[0];
        return new Error(new DecodeError(reason));
      }
    })(),
    (entry) => {
      let sequence = entry.sequence;
      let previous = entry.previous;
      return $result.try$(
        (() => {
          let sequence$1 = sequence;
          if (sequence$1 < 1) {
            return new Error(Denied$InvalidSequence$const);
          } else if (previous instanceof Some) {
            if (sequence === 1) {
              return new Error(Denied$UnexpectedPrevious$const);
            } else {
              return new Ok(undefined);
            }
          } else if (sequence === 1) {
            return new Ok(undefined);
          } else {
            return new Error(Denied$MissingPrevious$const);
          }
        })(),
        (_use0) => {
          
          return new Ok(entry);
        },
      );
    },
  );
}

export function read_signature(request) {
  let $ = $request.get_header(request, "authorization");
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1.startsWith("Signature ")) {
      let sig = $1.slice(10);
      return new Ok(sig);
    } else {
      return new Error(Denied$MissingSignature$const);
    }
  } else {
    return new Error(Denied$MissingSignature$const);
  }
}

/**
 * Checks that the entry is consistent with the previous entry
 * Pass in previous entry looked up by the proposed entry's previous cid.
 */
export function validate_integrity(proposed, previous_sequence) {
  let sequence = proposed.sequence;
  return $result.try$(
    (() => {
      let $ = (previous_sequence + 1) === sequence;
      if ($) {
        return new Ok(undefined);
      } else {
        return new Error(Denied$WrongSequence$const);
      }
    })(),
    (_use0) => {
      
      return new Ok(undefined);
    },
  );
}
