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
                            adapt =
                                { observed , source } : { email , name , posts , target } :
                                    ( write-lazy-shell-application.lib { input = input ; output = output ; } ).implementation
                                        {
                                            exports = [ ] ;
                                            mounts =
                                                {
                                                    "commit/error" = { source = observed.commit-error ; type = "read-write-bind-file" ; } ;
                                                    "commit/output" = { source = observed.commit-output ; type = "read-write-bind-file" ; } ;
                                                    "config/email/error" = { source = observed.config-email-error ; type = "read-write-bind-file" ; } ;
                                                    "config/email/output" = { source = observed.config-email-output ; type = "read-write-bind-file" ; } ;
                                                    "config/name/error" = { source = observed.confit-name-error ; type = "read-write-bind-file" ; } ;
                                                    "config/name/output" = { source = observed.confit-name-output ; type = "read-write-bind-file" ; } ;
                                                    error = { source = "2" ; type = "pipe" ; } ;
                                                    "status/error" = { source = observed.status-error ; type = "read-write-bind-file" ; } ;
                                                    "switch/error" = { source = observed.switch-error ; type = "read-write-bind-file" ; } ;
                                                    "switch/output" = { source = observed.switch-output ; type = "read-write-bind-file" ; } ;
                                                    top = { source = source ; type = "read-write-bind-directory" ; } ;
                                                } ;
                                            input = false ;
                                            name = "bootstrap" ;
                                            output = true ;
                                            posts = posts ;
                                            runtime-inputs = { config , pkgs , ... } : [ config.bootstrap config.sequential.packages.use pkgs.git ] ;
                                            text =

                                                ''
                                                    cd /mounts/top
                                                    STATUS="$( git status --porcelain 2>> /mounts/status/error )"
                                                    if [[ -n "$STATUS" ]]
                                                    then
                                                        printf '%s\n' "Working tree is not clean" >> /mounts/error
                                                        exit 9
                                                    fi
                                                    git switch --orphan "${ target }" >> /mounts/switch/output 2>> /mounts/switch/error
                                                    git config user.email "${ email }" >> /mounts/config-email/output 2>> /mounts/config-email/error
                                                    git config user.name "${ name }" >> /mounts/config-name/output 2>> /mounts/config-name/error
                                                    git commit -m "" --allow-empty --allow-empty-message >> /mounts/commit/output 2>> /mounts/commit/error
                                                '' ;
                                        } ;
                            channels = [ "commit-error" "commit-output" "config-email-error" "config-email-output" "config-name-error" "config-name-output" "source-error" "source-output" "switch-error" "switch-output" "status-error" ] ;
                            check =
                                system : runNixOSTest : { email , name , posts , target } @arguments : { setup , status , post-verification } : { commit-error , commit-output , config-email-error , config-email-output , config-name-error , config-name-output , error , source-error , source-output , switch-error , switch-output , status-error } @expected :
                                    let
                                        check-directory = "/build/bootstrap-core" ;
                                        observed = builtins.listToAttrs ( builtins.map ( channel : { name = channel ; value = "${ check-directory }/$ channel" ; } ) channels ) ;
                                        source = "${ check-directory }/source" ;
                                        in
                                            ( write-lazy-shell-application.lib { input = input ; output = output ; } ).check
                                                system
                                                runNixOSTest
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
                                                            mkdir --parents ${ source } ;
                                                            cd ${ source }
                                                            git init
                                                            setup
                                                        '' ;
                                                }
                                                ( adapt { observed = observed ; source = source ; } arguments )
                                                { arguments = [ ] ; exports = [ ] ; standard-input = null ; }
                                                { status = status ; standard-output = "" ; }
                                                {
                                                    runtime-inputs =

                                                    { pkgs , ... } : [ pkgs.diffutils ] ;
                                                    text =
                                                        builtins.concatLists
                                                            [
                                                                ( builtins.concatStringsSep "\n" ( builtins.map ( name : ''diff --unified ${ builtins.getAttr name expected } ${ builtins.getAttr name observed }'' ) ( builtins.attrNames expected ) ) )
                                                                ( builtins.concatStringsSep "\n" ( builtins.map ( name : ''diff --unified ${ builtins.getAttr name expected } ${ builtins.getAttr name observed }'' ) ( builtins.attrNames observed ) ) )
                                                            ] ;
                                                }
                                                {
                                                    runtime-inputs = { pkgs , ... } : [ pkgs.coreutils pkgs.git ] ;
                                                    text = post-verification ;
                                                } ;
                            implementation =
                                { config , lib , pkgs , ... } @module :
                                    let
                                        identified = input module ;
                                        in
                                            with identified ;
                                                {
                                                    config.baseline =
                                                        { email , name , posts , target } :
                                                            adapt
                                                                {
                                                                    observed = builtins.listToAttrs ( list.map ( channel : { name = channel ; value = "/dev/null" ; } ) ) ;
                                                                    source = "$( pwd )" ;
                                                                }
                                                                { email = email ; name = name ; posts = posts ; target = target ; } ;
                                                    imports =
                                                        [
                                                            ( write-lazy-shell-application.lib { input = input ; output = output ; } ).implementation
                                                        ] ;
                                                    options.baseline = lib.mkOption { type = lib.types.functionTo lib.types.package ; } ;
                                                } ;
                            in
                                {
                                    check = check  ;
                                    checks =
                                        system : runNixOSTest :
                                            {
                                                yes =
                                                    check
                                                        system
                                                        runNixOSTest
                                                        {
                                                            email = "right-yes@right" ;
                                                            name = "Right Yes" ;
                                                            posts = [ ] ;
                                                            target = "main" ;
                                                        }
                                                        {
                                                            setup = "" ;
                                                            status = 0 ;
                                                            post-verification = "" ;
                                                        }
                                                        {
                                                            commit-error = "" ;
                                                            commit-output = "" ;
                                                            config-email-error = "" ;
                                                            config-email-output = "" ;
                                                            config-name-error = "" ;
                                                            config-name-output = "" ;
                                                            error = "" ;
                                                            source-error = "" ;
                                                            source-output = "" ;
                                                            switch-error = "" ;
                                                            switch-output = "" ;
                                                            status-error = "" ;
                                                        } ;
                                            } ;
                                    implementation = output implementation ;
                                } ;
            } ;
}