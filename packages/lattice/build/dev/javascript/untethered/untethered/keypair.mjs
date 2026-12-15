import { CustomType as $CustomType } from "../gleam.mjs";

export class Keypair extends $CustomType {
  constructor(key_id, private_key, public_key) {
    super();
    this.key_id = key_id;
    this.private_key = private_key;
    this.public_key = public_key;
  }
}
export const Keypair$Keypair = (key_id, private_key, public_key) =>
  new Keypair(key_id, private_key, public_key);
export const Keypair$isKeypair = (value) => value instanceof Keypair;
export const Keypair$Keypair$key_id = (value) => value.key_id;
export const Keypair$Keypair$0 = (value) => value.key_id;
export const Keypair$Keypair$private_key = (value) => value.private_key;
export const Keypair$Keypair$1 = (value) => value.private_key;
export const Keypair$Keypair$public_key = (value) => value.public_key;
export const Keypair$Keypair$2 = (value) => value.public_key;
