{
    inputs =
        {
            sequential.url = "github:AFnRFCb7/404a4e0b-3126-4dcc-a59b-5590bc5917f6" ;
            write-lazy-shell-application.url = "github:AFnRFCb7/75785aa4-b09d-4224-92b3-f4ac9616efa2" ;
        } ;
    outputs =
        { self , sequential , write-lazy-shell-application } :
            {
                lib =
                    { input ? x : x , output ? x : x } :
                        let
                            adapter =
                                { channels , top } :
                                    let
                                        application =
                                            { email , meta , name , passthru , posts , target } :
                                                {
                                                    channels = channels ;
                                                    exports = [ ] ;
                                                    input = false ;
                                                    meta = meta ;
                                                    mounts =
                                                        {
                                                            top = { source = top ; type = "read-write-bind-directory" ; } ;
                                                        } ;
                                                    name = "bootstrap" ;
                                                    output = false ;
                                                    passthru = passthru ;
                                                    posts = posts ;
                                                    runtime-environment = { ... } : { EMAIL = email ; NAME = name ; TARGET = target ; } ;
                                                    runtime-inputs = { config , pkgs , ... } : [ config.sequential.packages.use pkgs.git ] ;
                                                    text =
                                                        ''
                                                            cd /mounts/top
                                                            STATUS="$( git status --porcelain 2>> /channels/status/standard-error )"
                                                            if [[ -n "$STATUS" ]]
                                                            then
                                                                printf '%s\n' "Working tree is not clean" >> /channels/release/standard-output
                                                                exit 9
                                                            fi
                                                            git switch --orphan "$TARGET" >> /channels/switch/standard-output 2>> /channels/switch/standard-error
                                                            git config user.email "$EMAIL" >> /channels/config-email/standard-output 2>> /channels/config-email/standard-error
                                                            git config user.name "$NAME" >> /channels/config-name/standard-output 2>> /channels/config-name/standard-error
                                                            git commit -m "" --allow-empty --allow-empty-message >> /channels/commit/standard-output 2>> /channels/commit/standard-error
                                                        '' ;
                                                } ;
                                        implementation =
                                            { config , lib , pkgs , ... } :
                                                {
                                                    config.bootstrap = { email , meta , name , passthru , posts , target } : config.write-lazy-shell-application ( application { channels = channels ; email = email ; meta = meta ; name = name ; passthru = passthru ; posts = posts ; target = target ; } ) ;
                                                    imports = [ ( write-lazy-shell-application.lib { input = input ; output = output ; } ).implementation ] ;
                                                    key = "2428759554684585" ;
                                                    options.bootstrap = lib.mkOption { type = lib.types.functionTo lib.types.package ; } ;
                                                } ;
                                        in
                                            {
                                                check =
                                                    check-directory : system : runNixOSTest : { posts , post-verification , redaction , setup , status } :
                                                        let
                                                            checker = write-lazy-shell-application.lib { input = input ; output = output ; } ;
                                                            commit-hash-redaction = "8571121975824821" ;
                                                            observed = builtins.listToAttrs channels ;
                                                            source = "${ check-directory }/top" ;
                                                            in
                                                                checker.check
                                                                    system
                                                                    runNixOSTest
                                                                    {
                                                                        runtime-inputs =
                                                                            { pkgs , ... } :
                                                                                [
                                                                                    pkgs.coreutils
                                                                                    pkgs.git
                                                                                    pkgs.gnugrep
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
                                                                                git init > /dev/null 2>&1
                                                                                setup
                                                                            '' ;
                                                                    }
                                                                    ( application { email = "checker@checker" ; meta = { ... } : { } ; name = "checker" ; passthru = { ... } : { } ; posts = posts ; target = "main" ; } )
                                                                    { arguments = [ ] ; exports = { } ; standard-input = null ; }
                                                                    { implementation = implementation ; status = status ; }
                                                                    {
                                                                        expected =
                                                                            {
                                                                                commit =
                                                                                    ''
                                                                                       [main (root-commit) ${ commit-hash-redaction }]
                                                                                    '' ;
                                                                            } ;
                                                                        normalization =
                                                                            {
                                                                                commit =
                                                                                    {
                                                                                        runtime-inputs = { pkgs , ... } : [ pkgs.git pkgs.gnused ];
                                                                                        text =
                                                                                            ''
                                                                                                HASH="$(git -C ${ check-directory }/top rev-parse --short HEAD)"
                                                                                                sed -e "s#$HASH#${ commit-hash-redaction }#" -e 's# $##' "$1"
                                                                                            '' ;
                                                                                    } ;
                                                                            } ;
                                                                    }
                                                                    {
                                                                        expected =
                                                                            {
                                                                                switch =
                                                                                    ''
                                                                                        Switched to a new branch 'main'
                                                                                    '' ;
                                                                            } ;
                                                                        normalization = { } ;
                                                                    }
                                                                    {
                                                                        runtime-inputs = { pkgs , ... } : [ pkgs.findutils pkgs.git ] ;
                                                                        text =
                                                                            ''
                                                                                find ${ check-directory }/top -mindepth 1 -maxdepth 1 -not -path '${ check-directory }/top/.git' | while read -r FILE
                                                                                do
                                                                                    echo "Found file outside .git $FILE" >&2
                                                                                    exit 9
                                                                                done
                                                                                COMMIT_MESSAGE="$( git -C ${ check-directory }/top log -1 --format=%B )"
                                                                                if [[ -n "$COMMIT_MESSAGE" ]]
                                                                                then
                                                                                    echo "Commit message is not empty: $COMMIT_MESSAGE" >&2
                                                                                    exit 9
                                                                                fi
                                                                            '' ;
                                                                    }
                                                                    {
                                                                        runtime-inputs = { pkgs , ... } : [ pkgs.coreutils pkgs.git ] ;
                                                                        text = post-verification ;
                                                                    } ;
                                                implementation = implementation ;
                                            } ;
                            channels = [ "commit" "config-email" "config-name" "release" "source" "switch" "status" ] ;
                            check =
                                let
                                    a =
                                        adapter
                                            {
                                                channels = channels ;
                                                top = "${ check-directory }/top" ;
                                            } ;
                                    check-directory = "/build/check/bootstrap" ;
                                    in a.check check-directory ;
                            in
                                {
                                    check = check ;
                                    checks =
                                        system : runNixOSTest :
                                            {
                                                easy =
                                                    check
                                                        system
                                                        runNixOSTest
                                                            {
                                                                posts = [ { runtime-inputs = { pkgs , ... } : [ pkgs.coreutils ] ; text = "true" ; } ] ;
                                                                post-verification = "" ;
                                                                redaction = "6968338867292686" ;
                                                                setup = "" ;
                                                                status = 0 ;
                                                            } ;
                                            } ;
                                    implementation =
                                        let
                                            a =
                                                adapter
                                                    {
                                                        channels =
                                                            [
                                                                { name = "commit" ; }
                                                                { name = "config-email" ; }
                                                                { name = "config-name" ; }
                                                                { name = "release" ; standard-output = false ; }
                                                                { name = "source" ; }
                                                                { name = "switch" ; }
                                                                { name = "status" ; }
                                                            ] ;
                                                        top = "$( pwd )" ;
                                                    } ;
                                            in a.implementation ;
                                } ;
            } ;
}