void R_init_bb3_extendr(void *dll);
void register_extendr_panic_hook(void);

void R_init_bb3(void *dll) {
    register_extendr_panic_hook();
    R_init_bb3_extendr(dll);
}
