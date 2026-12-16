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
                                            { email , name , posts , target } :
                                                {
                                                    channels = [ "status-error" "switch-output" "switch-error" "config-email-error" "config-email-output" "config-name-output" "config-name-error" "commit-output" "commit-error" ] ;
                                                    exports = [ ] ;
                                                    mounts =
                                                        builtins.listToAttrs
                                                            (
                                                                builtins.concatLists
                                                                    [
                                                                        ( builtins.map ( { name , value } : { name = "channels/${ name }" ; value = { source = value ; type = "read-write-bind-file" ; } ; } ) channels )
                                                                        [
                                                                            { name = "standard-error" ; value = { source = "2" ; type = "pipe" ; } ; }
                                                                            { name = "top" ; value = { source = top ; type = "read-write-bind-directory" ; } ; }
                                                                        ]
                                                                    ]
                                                            ) ;
                                                    input = false ;
                                                    name = "bootstrap" ;
                                                    output = false ;
                                                    posts = posts ;
                                                    runtime-inputs = { config , pkgs , ... } : [ config.sequential.packages.use pkgs.git ] ;
                                                    text =
                                                        ''
                                                            cd /mounts/top
                                                            STATUS="$( git status --porcelain 2>> /channels/status-error )"
                                                            if [[ -n "$STATUS" ]]
                                                            then
                                                                printf '%s\n' "Working tree is not clean" >> /mounts/standard-error
                                                                exit 9
                                                            fi
                                                            git switch --orphan "${ target }" >> /channels/switch-output 2>> /channels/switch-error
                                                            git config user.email "${ email }" >> /channels/config-email-output 2>> /channels/config-email-error
                                                            git config user.name "${ name }" >> /channels/config-name-output 2>> /channels/config-name-error
                                                            git commit -m "" --allow-empty --allow-empty-message >> /channels/commit-output 2>> /channels/commit-error
                                                        '' ;
                                                } ;
                                        implementation =
                                            { config , lib , pkgs , ... } :
                                                {
                                                    config.bootstrap = { email , name , posts , target } : config.write-lazy-shell-application ( application { channels = channels ; email = email ; name = name ; posts = posts ; target = target ; } ) ;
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
                                                                    ( application { email = "checker" ; name = "check" ; posts = posts ; target = "main" ; } )
                                                                    { arguments = [ ] ; exports = { } ; standard-input = null ; }
                                                                    { implementation = implementation ; status = status ; }
                                                                    {
                                                                        expected =
                                                                            {
                                                                                commit-output =
                                                                                    let
                                                                                        space = " " ;
                                                                                        in
                                                                                            ''
                                                                                               [main (root-commit) 6968338867292686]${ space }
                                                                                            '' ;
                                                                                switch-error =
                                                                                    ''
                                                                                        Switched to a new branch 'main'
                                                                                    '' ;
                                                                            } ;
                                                                        normalization =
                                                                            {
                                                                                commit-output =
                                                                                    {
                                                                                        runtime-inputs = { pkgs , ... } : [ pkgs.git pkgs.gnused ];
                                                                                        text =
                                                                                            ''
                                                                                                HASH="$(git -C "$HOST_DIRECTORY" rev-parse --short HEAD)"
                                                                                                sed -e "s#$HASH#COMMIT_HASH#" -e "s# $/##" "$1"
                                                                                            '' ;
                                                                                    };
                                                                            } ;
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
                            channels = [ "commit-error" "commit-output" "config-email-error" "config-email-output" "config-name-error" "config-name-output" "source-error" "source-output" "switch-error" "switch-output" "status-error" ] ;
                            check =
                                let
                                    a =
                                        adapter
                                            {
                                                channels = builtins.map ( channel : { name = channel ; value = "${ check-directory }/channels/${ channel }" ; } ) channels ;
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
                                                        channels = builtins.map ( channel : { name = channel ; value = "/dev/null" ; } ) channels ;
                                                        top = "$( pwd )" ;
                                                    } ;
                                            in a.implementation ;
                                } ;
            } ;
}