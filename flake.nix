{
    inputs =
        {
            write-lazy-shell-application.url = "github:AFnRFCb7/75785aa4-b09d-4224-92b3-f4ac9616efa2" ;
        } ;
    outputs =
        { self , write-lazy-shell-application } :
            {
                lib =
                    { input ? x : x , output ? x : x } :
                        let
                            check =
                                system : runNixOSTest : { email , name , setup , status , posts , post-verification , target } :
                                    ( write-lazy-shell-application.lib { input = input ; output = output ; } ).check
                                        {
                                            runtime-inputs =
                                                { pkgs , ... } :
                                                    [
                                                        pkgs.coreutils
                                                        pkgs.git
                                                        (
                                                            pkgs.writeShellApplication
                                                                {
                                                                    name = "setup" ;
                                                                    runtimeInputs = [ pkgs.coreutils pkgs.git ] ;
                                                                    text = setup ;
                                                                }
                                                        )
                                                    ] ;
                                            text =
                                                ''
                                                    cd /mounts/top
                                                    git init > /mounts/trash 2>&1
                                                    setup
                                                '' ;
                                        }
                                        {
                                            exports = { } ;
                                            mounts = { top = { source = "$( pwd )" ; type = "read-write-bind-directory" ; } ; trash = { source = "/dev/null" ; type = "read-write-bind-file" ; } ; } ;
                                            input = false ;
                                            name = "bootstrap" ;
                                            output = false ;
                                            posts = posts ;
                                            runtime-inputs = { pkgs , ... } : [ pkgs.coreutils pkgs.git ] ;
                                            text = text { email = email ; name = name ; target = target ; } ;
                                        }
                                        {
                                            arguments = [ ] ;
                                            exports = [ ] ;
                                            standard-input = null ;
                                        }
                                        {
                                            status = status ;
                                            standard-output = "" ;
                                        }
                                        {
                                            runtime-inputs = { pkgs , ... } : [ pkgs.coreutils pkgs.git ] ;
                                            text =
                                                ''
                                                    STATUS="$( git status --porcelain )"
                                                    if [[ -n "$STATUS" ]]
                                                    then
                                                        printf '%s\n' "Working tree is not clean" >&2
                                                        exit 9
                                                    fi
                                                    MESSAGE="$( git log -1 --format=%B )"
                                                    if [[ -n "$MESSAGE" ]]
                                                    then
                                                        printf '%s\n' "non-empty git commit message" >&2
                                                        exit 9
                                                    fi
                                                    BRANCH="$( git rev-parse --abbrev-ref HEAD )"
                                                    if [[ "$BRANCH" != "${ target }" ]]
                                                    then
                                                        printf '%s\n' "not right branch" >&2
                                                        exit 9
                                                    fi
                                                '' ;
                                        }
                                        {
                                            runtime-inputs = { pkgs , ... } : [ pkgs.coreutils pkgs.git ] ;
                                            text = post-verification ;
                                        }
                                    ;
                            implementation =
                                { config , lib , pkgs , ... } @module :
                                    let
                                        identified = input module ;
                                        in
                                            with identified ;
                                                {
                                                    config.baseline =
                                                        { email , name , posts , target } :
                                                            config.write-lazy-shell-application
                                                                {
                                                                    exports = [ ] ;
                                                                    mounts = { top = { source = "$( pwd )" ; type = "read-write-bind-directory" ; } ; } ;
                                                                    input = false ;
                                                                    name = "bootstrap" ;
                                                                    output = true ;
                                                                    posts = posts ;
                                                                    runtime-inputs = { pkgs , ... } : [ config.bootstrap config.sequential.packages.use pkgs.git ] ;
                                                                    text = text { email = email ; name = name ; target = target ; } ;
                                                                } ;
                                                    imports =
                                                        [
                                                            ( write-lazy-shell-application.lib { input = input ; output = output ; } ).implementation
                                                        ] ;
                                                    options.baseline = lib.mkOption { type = lib.types.functionTo lib.types.package ; } ;
                                                } ;
                            text =
                                { email , name , target } :
                                    ''
                                        cd /mounts/top
                                        STATUS="$( git status --porcelain )"
                                        if [[ -n "$STATUS" ]]
                                        then
                                            printf '%s\n' "Working tree is not clean" >&2
                                            exit 9
                                        fi
                                        git switch --orphan "${ target }" || exit 9
                                        git config user.email "${ email }"
                                        git config user.name "${ name }"
                                        git commit -m "" --allow-empty --allow-empty-message
                                    '' ;
                            in
                                {
                                    check = check  ;
                                    checks =
                                        system : runNixOSTest :
                                            {
                                                no =
                                                    check
                                                        system
                                                        runNixOSTest
                                                        {
                                                            email = "right-no@right" ;
                                                            name = "Right No" ;
                                                            setup =
                                                                ''
                                                                    git switch --orphan main
                                                                    git config user.email WRONG
                                                                    git config user.name WRONG@WRONG
                                                                    git commit -m "" --allow-empty --allow-empty-message
                                                                    git switch --create orphan main
                                                                '' ;
                                                            status = 9 ;
                                                            posts = [ ] ;
                                                            post-verification = "" ;
                                                            target = "main" ;
                                                        } ;
                                                yes =
                                                    check
                                                        system
                                                        runNixOSTest
                                                        {
                                                            email = "right-yes@right" ;
                                                            name = "Right Yes" ;
                                                            setup = "" ;
                                                            status = 0 ;
                                                            posts = [ ] ;
                                                            post-verification = "" ;
                                                            target = "main" ;
                                                        } ;
                                            } ;
                                    implementation = output implementation ;
                                } ;
            } ;
}