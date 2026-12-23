export default {
  '*.{json,yml,yaml,md,mjs,cjs}': ['prettier --write'],
  '*.tf': ['terraform fmt'],
};
